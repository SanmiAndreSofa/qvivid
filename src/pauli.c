#include <R.h>
#include <Rinternals.h>
#include <R_ext/Utils.h>

/* Evaluate <psi|P|psi> in the computational basis. Only the real part
   survives because each Pauli word is Hermitian. The two masks select
   bit flips (X/Y) and sign changes (Z/Y) on the original basis index. */
SEXP qv_pauli(SEXP state, SEXP masks) {
  if (TYPEOF(state) != CPLXSXP || TYPEOF(masks) != INTSXP ||
      !isMatrix(masks) || nrows(masks) != 3) {
    error("Expected complex amplitudes and a three-row integer mask matrix.");
  }
  R_xlen_t n = XLENGTH(state);
  if (n < 2 || n > 1073741824 || (n & (n - 1)) != 0) {
    error("Invalid Pauli statevector length.");
  }
  const Rcomplex *psi = COMPLEX(state);
  const int *params = INTEGER(masks);
  SEXP out = PROTECT(allocVector(REALSXP, ncols(masks)));
  for (int j = 0; j < ncols(masks); ++j, params += 3) {
    unsigned int flip = (unsigned int) params[0];
    unsigned int sign = (unsigned int) params[1];
    int turns = params[2];
    if (flip >= (unsigned int) n || sign >= (unsigned int) n ||
        turns < 0 || turns > 3) {
      error("Invalid Pauli mask.");
    }
    double total = 0, correction = 0;
    for (unsigned int i = 0; i < (unsigned int) n; ++i) {
      if ((i & 262143U) == 0) R_CheckUserInterrupt();
      unsigned int parity = i & sign;
      parity ^= parity >> 16;
      parity ^= parity >> 8;
      parity ^= parity >> 4;
      parity ^= parity >> 2;
      parity ^= parity >> 1;
      Rcomplex a = psi[i], b = psi[i ^ flip];
      double value = (turns & 1) ? a.r * b.i - a.i * b.r
                                 : a.r * b.r + a.i * b.i;
      if ((parity ^ (unsigned int)(turns >> 1)) & 1U) value = -value;
      /* Compensated summation for long, nearly cancelling distributions. */
      double adjusted = value - correction;
      double next = total + adjusted;
      correction = (next - total) - adjusted;
      total = next;
    }
    REAL(out)[j] = total;
  }
  UNPROTECT(1);
  return out;
}
