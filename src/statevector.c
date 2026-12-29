#include <R.h>
#include <Rinternals.h>
#include <R_ext/Utils.h>

#define QV_INTERRUPT_INTERVAL ((R_xlen_t) 262144)

static Rcomplex qv_add(Rcomplex left, Rcomplex right) {
  Rcomplex result;
  result.r = left.r + right.r;
  result.i = left.i + right.i;
  return result;
}

static Rcomplex qv_multiply(Rcomplex left, Rcomplex right) {
  Rcomplex result;
  result.r = left.r * right.r - left.i * right.i;
  result.i = left.r * right.i + left.i * right.r;
  return result;
}

static R_xlen_t qv_dimension(SEXP state) {
  if (TYPEOF(state) != CPLXSXP) {
    error("Native state must use complex storage.");
  }
  R_xlen_t n = XLENGTH(state);
  if (n < 2 || (n & (n - 1)) != 0) {
    error("Native statevector length must be a power of two of at least two.");
  }
  return n;
}

static R_xlen_t qv_mask(int qubit, R_xlen_t dimension) {
  /* Bound the shift before evaluating it, including for NA_INTEGER. */
  if (qubit < 1 || qubit > 30) {
    error("Native qubit indices must be between 1 and 30.");
  }
  R_xlen_t mask = ((R_xlen_t) 1) << (qubit - 1);
  if (mask >= dimension) {
    error("Native qubit index exceeds the statevector dimension.");
  }
  return mask;
}

static int qv_single_index(SEXP qubit) {
  if (TYPEOF(qubit) != INTSXP || XLENGTH(qubit) != 1) {
    error("Expected one integer native qubit index.");
  }
  return INTEGER_ELT(qubit, 0);
}

static const Rcomplex *qv_gate(SEXP matrix, int size) {
  if (TYPEOF(matrix) != CPLXSXP || XLENGTH(matrix) != size * size ||
      !isMatrix(matrix) || nrows(matrix) != size || ncols(matrix) != size) {
    error("Expected a complex %d x %d gate matrix.", size, size);
  }
  return COMPLEX(matrix);
}

static int qv_is_real(Rcomplex z, double expected) {
  return z.r == expected && z.i == 0;
}

/* Match the dense kernel's zero-initialized sum: Arg(-1-0i) is -pi,
   whereas Arg(-1+0i) is pi. This matters for reported phases. */
static Rcomplex qv_phase_product(Rcomplex factor, Rcomplex amplitude) {
  Rcomplex z = qv_multiply(factor, amplitude);
  if (z.i == 0) z.i = 0;
  return z;
}

static void qv_swap(Rcomplex *left, Rcomplex *right) {
  Rcomplex tmp = *left;
  *left = *right;
  *right = tmp;
}

static void qv_apply_one(Rcomplex *output, R_xlen_t dimension, SEXP matrix, int qubit) {
  R_xlen_t stride = qv_mask(qubit, dimension);
  const Rcomplex *gate = qv_gate(matrix, 2);
  int diagonal = qv_is_real(gate[1], 0) && qv_is_real(gate[2], 0);
  int flip = qv_is_real(gate[0], 0) && qv_is_real(gate[1], 1) &&
             qv_is_real(gate[2], 1) && qv_is_real(gate[3], 0);
  R_xlen_t processed = 0;
  for (R_xlen_t block = 0; block < dimension; block += 2 * stride) {
    for (R_xlen_t offset = 0; offset < stride; ++offset) {
      R_xlen_t i = block + offset;
      R_xlen_t j = i + stride;
      if (diagonal) {
        if (!qv_is_real(gate[0], 1)) output[i] = qv_phase_product(gate[0], output[i]);
        if (!qv_is_real(gate[3], 1)) output[j] = qv_phase_product(gate[3], output[j]);
      } else if (flip) {
        qv_swap(output + i, output + j);
      } else {
        Rcomplex a = output[i];
        Rcomplex b = output[j];
        output[i] = qv_add(qv_multiply(gate[0], a), qv_multiply(gate[2], b));
        output[j] = qv_add(qv_multiply(gate[1], a), qv_multiply(gate[3], b));
      }
      if ((++processed & (QV_INTERRUPT_INTERVAL - 1)) == 0) {
        R_CheckUserInterrupt();
      }
    }
  }
}

/* Compare every entry exactly. A custom gate may have any label, or differ
   from a named gate by a tiny but meaningful rotation. */
enum qv_gate_kind { QV_DENSE, QV_CX, QV_CZ, QV_SWAP };

static enum qv_gate_kind qv_classify(const Rcomplex *gate) {
  int cx = 1, cz = 1, swap = 1;
  for (int i = 0; i < 16; ++i) {
    cx &= qv_is_real(gate[i], i == 0 || i == 5 || i == 11 || i == 14);
    cz &= qv_is_real(gate[i], i == 15 ? -1 : (i == 0 || i == 5 || i == 10));
    swap &= qv_is_real(gate[i], i == 0 || i == 6 || i == 9 || i == 15);
  }
  if (cx) return QV_CX;
  if (cz) return QV_CZ;
  if (swap) return QV_SWAP;
  return QV_DENSE;
}

static void qv_apply_two(
    Rcomplex *output, R_xlen_t dimension, SEXP matrix, int qubit1, int qubit2) {
  R_xlen_t mask1 = qv_mask(qubit1, dimension);
  R_xlen_t mask2 = qv_mask(qubit2, dimension);
  if (mask1 == mask2) {
    error("Native two-qubit gates require distinct indices.");
  }
  const Rcomplex *gate = qv_gate(matrix, 4);
  enum qv_gate_kind kind = qv_classify(gate);
  R_xlen_t hi = mask1 > mask2 ? mask1 : mask2;
  R_xlen_t lo = mask1 > mask2 ? mask2 : mask1;
  R_xlen_t processed = 0;

  /* Enumerate only bases with both selected bits clear. The traversal
     uses sorted masks, but the matrix order always follows the caller. */
  for (R_xlen_t block = 0; block < dimension; block += 2 * hi) {
    for (R_xlen_t start = block; start < block + hi; start += 2 * lo) {
      for (R_xlen_t base = start; base < start + lo; ++base) {
        Rcomplex *a = output + base;
        if (kind == QV_CX) {
          qv_swap(a + mask1, a + mask1 + mask2);
        } else if (kind == QV_CZ) {
          Rcomplex *z = a + mask1 + mask2;
          z->r = -z->r;
          z->i = 0.0 - z->i;
        } else if (kind == QV_SWAP) {
          qv_swap(a + mask1, a + mask2);
        } else {
          R_xlen_t offsets[4] = {0, mask2, mask1, mask1 + mask2};
          Rcomplex input[4] = {a[0], a[mask2], a[mask1], a[mask1 + mask2]};
          for (int row = 0; row < 4; ++row) {
            Rcomplex sum;
            sum.r = sum.i = 0;
            for (int column = 0; column < 4; ++column) {
              sum = qv_add(sum, qv_multiply(gate[row + 4 * column], input[column]));
            }
            a[offsets[row]] = sum;
          }
        }
        if ((++processed & (QV_INTERRUPT_INTERVAL - 1)) == 0) {
          R_CheckUserInterrupt();
        }
      }
    }
  }
}

/* Individual calls preserve all earlier states for trajectory recording. */
SEXP qv_apply_1q(SEXP state, SEXP matrix, SEXP qubit) {
  R_xlen_t dimension = qv_dimension(state);
  SEXP output = PROTECT(duplicate(state));
  qv_apply_one(COMPLEX(output), dimension, matrix, qv_single_index(qubit));
  UNPROTECT(1);
  return output;
}

SEXP qv_apply_2q(SEXP state, SEXP matrix, SEXP qubit1, SEXP qubit2) {
  R_xlen_t dimension = qv_dimension(state);
  SEXP output = PROTECT(duplicate(state));
  qv_apply_two(COMPLEX(output), dimension, matrix,
               qv_single_index(qubit1), qv_single_index(qubit2));
  UNPROTECT(1);
  return output;
}

/* A non-recorded simulation needs only one private working state. */
SEXP qv_apply_batch(SEXP state, SEXP matrices, SEXP qubits) {
  R_xlen_t dimension = qv_dimension(state);
  if (TYPEOF(matrices) != VECSXP || TYPEOF(qubits) != VECSXP ||
      XLENGTH(matrices) != XLENGTH(qubits)) {
    error("Native gates and qubits must be lists of the same length.");
  }

  SEXP output = PROTECT(duplicate(state));
  Rcomplex *values = COMPLEX(output);
  for (R_xlen_t i = 0; i < XLENGTH(matrices); ++i) {
    if ((i & 1023) == 0) R_CheckUserInterrupt();
    SEXP matrix = VECTOR_ELT(matrices, i);
    SEXP targets = VECTOR_ELT(qubits, i);
    if (TYPEOF(targets) != INTSXP ||
        (XLENGTH(targets) != 1 && XLENGTH(targets) != 2)) {
      error("Every native gate requires one or two integer qubit indices.");
    }
    if (XLENGTH(targets) == 1) {
      qv_apply_one(values, dimension, matrix, INTEGER_ELT(targets, 0));
    } else {
      qv_apply_two(values, dimension, matrix,
                   INTEGER_ELT(targets, 0), INTEGER_ELT(targets, 1));
    }
  }
  UNPROTECT(1);
  return output;
}
