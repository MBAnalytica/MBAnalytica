(* ::Package:: *)

(* mbeFlagGuard.m -- the global switches of the vendored packages survive an interrupted call.

   HPL and HypExp change their automatic-conversion switches by plain global assignment for the duration of an
   internal step and put the old values back at the end of it; HypExp does so for a whole expansion.  A call that is
   interrupted in between (a time limit, a memory limit, an abort) never reaches the line that restores them, and the
   kernel keeps the changed switches for the rest of its life: HPL words are no longer converted or reduced when they
   evaluate, expressions reach the closers in another form, and a term that closes in seconds in a fresh kernel is
   refused.  No value is affected (every value is gated), but a refusal then depends on the history of the kernel.

   Two layers.
   (1) The routines of HypExp that switch are wrapped by their saved definitions: the switches are Block-ed to their
       values at entry, so that every exit, completed or interrupted, leaves them as they were found.  A completed
       call behaves exactly as before, since the package restores its own switches before it returns.
   (2) mbeFlagGuardRestore[tag] puts every guarded switch back to its value at the end of the loader and reports the
       ones it found changed.  The handler, the closing chain and the pool workers call it at the boundaries of their
       units of work (an item, a closing stage, a piece), outside any Block of their own on these switches.
   mbeFlagGuardBlock[body] is the Block of layer (1) for other callers.

   The file may be loaded before HypExp (a worker that loads HypExp on demand): mbeFlagGuardInstall[] is then called
   again by the wrapped loader routine of the core, and the reference values are taken when HypExp has set its own.
   Switches of a package that is not loaded are left alone. *)

Global`$mbeFlagGuardNames = {"$HPLAutoLogExtract", "$HPLAutoConvertToKnownFunctions", "$HPLAutoProductExpand",
   "$HPLAutoReduceToMinimalSet", "$HPLAutoConvertToSimplerArgument", "$HPLAnalyticContinuationSign",
   "$HypExpPolyLogRules", "PLT$AutoConvertToKnownConstants", "PLT$ShuffleRegularisation"};

(* a switch without a value shows up as its own symbol *)
Global`mbeFlagGuardCurrent[] := {HPL`$HPLAutoLogExtract, HPL`$HPLAutoConvertToKnownFunctions, HPL`$HPLAutoProductExpand,
   HPL`$HPLAutoReduceToMinimalSet, HPL`$HPLAutoConvertToSimplerArgument, HPL`$HPLAnalyticContinuationSign,
   HypExp`$HypExpPolyLogRules, PolyLogTools`PLT$AutoConvertToKnownConstants, PolyLogTools`PLT$ShuffleRegularisation};
Global`mbeFlagGuardValueQ[v_] := v === True || v === False || v === 1 || v === -1;

Global`mbeFlagGuardSetOne[k_Integer, v_] := Switch[k,
   1, HPL`$HPLAutoLogExtract = v, 2, HPL`$HPLAutoConvertToKnownFunctions = v, 3, HPL`$HPLAutoProductExpand = v,
   4, HPL`$HPLAutoReduceToMinimalSet = v, 5, HPL`$HPLAutoConvertToSimplerArgument = v,
   6, HPL`$HPLAnalyticContinuationSign = v, 7, HypExp`$HypExpPolyLogRules = v,
   8, PolyLogTools`PLT$AutoConvertToKnownConstants = v, 9, PolyLogTools`PLT$ShuffleRegularisation = v];

(* layer (1): Block to the values at entry, package by package *)
SetAttributes[{Global`mbeFlagGuardBlock, Global`mbeFlagGuardBlockHPL, Global`mbeFlagGuardBlockHypExp,
   Global`mbeFlagGuardBlockPLT}, HoldAll];
Global`mbeFlagGuardBlockHPL[body_] := If[AllTrue[Take[Global`mbeFlagGuardCurrent[], 6], Global`mbeFlagGuardValueQ],
   Block[{HPL`$HPLAutoLogExtract = HPL`$HPLAutoLogExtract,
     HPL`$HPLAutoConvertToKnownFunctions = HPL`$HPLAutoConvertToKnownFunctions,
     HPL`$HPLAutoProductExpand = HPL`$HPLAutoProductExpand,
     HPL`$HPLAutoReduceToMinimalSet = HPL`$HPLAutoReduceToMinimalSet,
     HPL`$HPLAutoConvertToSimplerArgument = HPL`$HPLAutoConvertToSimplerArgument,
     HPL`$HPLAnalyticContinuationSign = HPL`$HPLAnalyticContinuationSign}, body], body];
Global`mbeFlagGuardBlockHypExp[body_] := If[Global`mbeFlagGuardValueQ[HypExp`$HypExpPolyLogRules],
   Block[{HypExp`$HypExpPolyLogRules = HypExp`$HypExpPolyLogRules}, body], body];
Global`mbeFlagGuardBlockPLT[body_] := If[Global`mbeFlagGuardValueQ[PolyLogTools`PLT$AutoConvertToKnownConstants] &&
    Global`mbeFlagGuardValueQ[PolyLogTools`PLT$ShuffleRegularisation],
   Block[{PolyLogTools`PLT$AutoConvertToKnownConstants = PolyLogTools`PLT$AutoConvertToKnownConstants,
     PolyLogTools`PLT$ShuffleRegularisation = PolyLogTools`PLT$ShuffleRegularisation}, body], body];
Global`mbeFlagGuardBlock[body_] :=
  Global`mbeFlagGuardBlockHPL[Global`mbeFlagGuardBlockHypExp[Global`mbeFlagGuardBlockPLT[body]]];

(* layer (2): back to the reference values; True when something had to be restored *)
If[! IntegerQ[Global`$mbeFlagGuardCount], Global`$mbeFlagGuardCount = 0];
Global`mbeFlagGuardRestore[tag_ : ""] := Module[{cur = Global`mbeFlagGuardCurrent[], base = Global`$mbeFlagGuardBaseline, bad},
   If[! ListQ[base] || Length[base] =!= Length[cur], False,
     bad = Select[Range[Length[cur]], Global`mbeFlagGuardValueQ[base[[#]]] && cur[[#]] =!= base[[#]] &];
     If[bad === {}, False,
       Do[Global`mbeFlagGuardSetOne[k, base[[k]]], {k, bad}];
       Global`$mbeFlagGuardCount++;
       Print["[flag-guard] ", If[StringQ[tag] && tag =!= "", tag <> ": ", ""],
         "package switches left changed by an interrupted call, restored: ", Global`$mbeFlagGuardNames[[bad]]];
       True]]];

(* a routine is wrapped once; the wrapper steps aside for the calls made inside it *)
Global`mbeFlagGuardWrap[f_Symbol] := If[DownValues[f] === {} || TrueQ[Global`mbeFlagGuardWrappedQ[f]], False,
   Global`mbeFlagGuardWrappedQ[f] = True;
   With[{prot = MemberQ[Attributes[f], Protected]},
     If[prot, Unprotect[f]];
     DownValues[f] = Prepend[DownValues[f],
       HoldPattern[f[args___]] :> Block[{Global`$mbeFlagGuardInside = True}, Global`mbeFlagGuardBlock[f[args]]] /;
         ! TrueQ[Global`$mbeFlagGuardInside]];
     If[prot, Protect[f]]];
   True];

(* HypExp is not reliable for a hypergeometric function with an upper parameter that tends to a negative half-integer
   (in general a negative number that is no integer) and a lower parameter that tends to an integer.  Of 96 random 2F1
   blocks at the argument -1/3 over the integer parts {-1, 0, 1, 2} x {-3/2, -1/2, 1/2, 3/2} x {-1, 0, 1, 2, 1/2, -1/2} it
   gave wrong coefficients, without its failure marker, for 28 of the 32 blocks of this class and for none outside it.  In
   the one-fold towers of the Subtraction method, 2F1(1 - 2e, -1/2 - 3e/2; -2 - 3e; -x) had 0.954 instead of 0.915 as its
   coefficient of e^0 at x = 1/3, which made the e^1 of Gamma[-z] Gamma[1 - 2 e + z] Gamma[-1/2 - 3 e/2 + z] x^z/
   Gamma[-2 - 3 e + z] wrong, and 2F1(-1/2 + e/2, 1/2 + 3 e; -2 + e/2; -x) lost its pole, with the failure marker on the
   coefficient of e^0 only: the missing pole met a prefactor that vanishes with e, and the e^0 of the integral came out
   as 0 (review of 6aa6797).  At the argument 1 the same class can be right: 2F1(-5/2 - 3e, -3/2 - 5e/2; -1 - 3e/2; 1)
   was expanded exactly, and the second Barnes lemmas that need it were evaluated.
   The wrapper therefore refuses every expansion that carries the failure marker anywhere (the coefficients below a
   marked one come out as zero), and an expansion of a function of this class, or one with an upper parameter equal to a
   lower one, unless its coefficients agree with Cauchy integrals on two circles in the regulator (below), at two exact
   values of any other symbol (1/3 and 2/7, then 1/7 and 3/11).  A function of this class that cannot be checked (a
   divergent sum at the argument 1, a value that is no number, a reference that is not accurate enough) is refused.  The refusal is $Failed, which every caller treats as a block
   it could not expand *)
Global`mbeHypExpParameters[expr_] := Join[
   Cases[{expr}, HypergeometricPFQ[n_List, d_List, z_] :> {n, d, z}, {0, Infinity}],
   Cases[{expr}, Hypergeometric2F1[a_, b_, c_, z_] :> {{a, b}, {c}, z}, {0, Infinity}]];
Global`mbeHypExpUnreliableQ[expr_, ep_] := AnyTrue[Global`mbeHypExpParameters[expr], Function[nd,
   Module[{n0 = nd[[1]] /. ep -> 0, d0 = nd[[2]] /. ep -> 0},
     (AnyTrue[n0, NumericQ[#] && TrueQ[# < 0] && ! IntegerQ[#] &] && AnyTrue[d0, IntegerQ]) ||
       IntersectingQ[Expand[nd[[1]]], Expand[nd[[2]]]]]]];
(* The check of an expansion of this class compares its coefficients, one by one, with the Cauchy integrals
   (1/64) Sum_j f(r w^j) (r w^j)^-k on two circles, of radii r and r/2, with r a power of 2 between R/8 and R/4.  R is the
   distance from ep = 0 to the nearest other singularity of the function in ep, found from the parameters with no cutoff:
   a lower parameter c0 + c1 ep, or the argument of a Gamma function, has poles where it is 0, -1, -2, ...; at the
   argument 1 the series converges only where the excess of the lower over the upper parameters has a positive real
   part; and R is at most 1/c, with c the largest coefficient of ep in the parameters (and in the exponents of powers),
   the scale on which the function changes.  A dependence on ep through anything else makes a check impossible.  A
   coefficient is accepted when it agrees with the integral on the larger circle to 10^-12 of its size or to 10^-30 of
   the bound M r^-k of the Cauchy estimate (M the largest value on that circle), and only when the error of the
   reference, the rounding errors of both integrals and of the coefficient (from the accuracy of the numbers) and the
   difference between the two circles (which measures the aliasing), is a hundred times below that tolerance; otherwise
   the block cannot be checked.  Every coefficient is compared, from below the deepest possible pole (the number of
   lower parameters and Gamma arguments that tend to nonpositive integers) to the highest order of the expansion.
   The tolerances scale with the regulator: under ep -> ep/lambda the radii scale with the singularities and every
   coefficient with lambda^-k, together with its tolerance.  Before, one tolerance, 10^-12 of the largest coefficient,
   served all of them, so that a large pole hid a wrong finite part (with ep -> ep/10^14, 2F1(1 - 2 ep, -1/2 - 3 ep/2;
   -2 - 3 ep; -1/3) was accepted with 0.954 instead of 0.915 as its coefficient of ep^0), and the poles of a lower
   parameter were sought among its first 13 values only (for -21 + 100 ep the circle, of radius 9/400, enclosed the poles
   at ep = 1/100 and -1/100 and gave the coefficients of an annulus) (review of 872a50e) *)
Global`mbeHypExpLinearQ[p_, ep_] := With[{q = Expand[p]},
   PolynomialQ[q, ep] && Exponent[q, ep] <= 1 && NumericQ[q /. ep -> 0] && NumericQ[Coefficient[q, ep]]];
(* the distance from ep = 0 to the nearest pole other than ep = 0 itself of a function with poles where the linear l is
   a nonpositive integer; Infinity when l does not depend on ep *)
Global`mbeHypExpPoleDistance[l_, ep_] := Module[{q = Expand[l], c0, c1, n0, ns, ds},
   c0 = q /. ep -> 0;
   c1 = Coefficient[q, ep];
   If[PossibleZeroQ[c1], Return[Infinity, Module]];
   n0 = Floor[-Re[c0]];
   ns = Select[Union[{0, n0 - 1, n0, n0 + 1, n0 + 2}], # >= 0 &];
   ds = Select[Map[Abs[# + c0] &, ns], ! PossibleZeroQ[#] &];
   Min[ds]/Abs[c1]];
(* {R, the number of factors that can have a pole at ep = 0}, or None *)
Global`mbeHypExpSingularities[expr_, ep_] := Catch[Module[{pars, rest, gam, pows, dist = {}, scale = {0}, poles = 0},
   pars = Global`mbeHypExpParameters[expr];
   Do[Module[{num = pd[[1]], den = pd[[2]], z = pd[[3]], exc},
       If[! FreeQ[z, ep] || ! NumericQ[z] || ! AllTrue[Join[num, den], Global`mbeHypExpLinearQ[#, ep] &],
         Throw[None, "mbeHypExpSingularities"]];
       If[Length[num] > Length[den] + 1 && ! PossibleZeroQ[z], Throw[None, "mbeHypExpSingularities"]];
       Do[AppendTo[dist, Global`mbeHypExpPoleDistance[d, ep]];
         If[With[{d0 = Expand[d] /. ep -> 0}, IntegerQ[d0] && d0 <= 0], poles++], {d, den}];
       scale = Join[scale, Map[Abs[Coefficient[Expand[#], ep]] &, Join[num, den]]];
       If[Length[num] === Length[den] + 1 && TrueQ[z == 1],
         exc = Expand[Total[den] - Total[num]];
         If[! TrueQ[Re[exc /. ep -> 0] > 0], Throw[None, "mbeHypExpSingularities"]];
         If[! PossibleZeroQ[Coefficient[exc, ep]], AppendTo[dist, Re[exc /. ep -> 0]/Abs[Coefficient[exc, ep]]]]]],
     {pd, pars}];
   rest = expr /. {_HypergeometricPFQ -> 1, _Hypergeometric2F1 -> 1};
   gam = Cases[{rest}, Gamma[g_] :> g, {0, Infinity}];
   If[! AllTrue[gam, Global`mbeHypExpLinearQ[#, ep] &], Throw[None, "mbeHypExpSingularities"]];
   Do[AppendTo[dist, Global`mbeHypExpPoleDistance[g, ep]];
     If[With[{g0 = Expand[g] /. ep -> 0}, IntegerQ[g0] && g0 <= 0], poles++];
     AppendTo[scale, Abs[Coefficient[Expand[g], ep]]], {g, gam}];
   rest = rest /. _Gamma -> 1;
   pows = Cases[{rest}, Power[b_, e_] /; FreeQ[b, ep] && ! FreeQ[e, ep] :> {b, e}, {0, Infinity}];
   If[! AllTrue[pows, NumericQ[#[[1]]] && ! PossibleZeroQ[#[[1]]] && Global`mbeHypExpLinearQ[#[[2]], ep] &],
     Throw[None, "mbeHypExpSingularities"]];
   scale = Join[scale, Map[Abs[Coefficient[Expand[#[[2]]], ep]] Max[1, Ceiling[Abs[N[Log[#[[1]]]]]]] &, pows]];
   rest = rest /. Power[b_, e_] /; FreeQ[b, ep] && ! FreeQ[e, ep] -> 1;
   If[! PolynomialQ[Expand[rest], ep], Throw[None, "mbeHypExpSingularities"]];
   If[Max[scale] > 0, AppendTo[dist, 1/Max[scale]]];
   {If[dist === {}, 1, Min[dist]], poles}], "mbeHypExpSingularities"];
(* the coefficients k of ks of the Cauchy integral on the circle of radius rho with nn nodes, their rounding errors and
   the largest absolute value on the circle; None when a value is no number *)
Global`mbeHypExpCauchy[e1_, ep_, rho_, nn_Integer, ks_List] := Module[{nodes, vals, coef},
   nodes = Table[rho Exp[2 Pi I j/nn], {j, 0, nn - 1}];
   vals = Quiet[Map[N[e1 /. ep -> #, 60] &, nodes]];
   If[! VectorQ[vals, NumberQ] || ! AllTrue[vals, Precision[#] =!= MachinePrecision &], Return[None, Module]];
   coef = Map[Function[k, Total[vals nodes^(-k)]/nn], ks];
   {coef, Map[Global`mbeHypExpError, coef], Max[Map[SetPrecision[Abs[#], Infinity] &, vals]]}];
(* the absolute error of a number, from its accuracy; 0 for an exact number *)
Global`mbeHypExpError[q_] := If[Precision[q] === Infinity, 0, 10^(-Accuracy[q])];
(* True when the expansion agrees with the Cauchy integrals at both points, False when it disagrees, None when no check
   is possible *)
Global`mbeHypExpCheck[expr_, ep_, res_, depth_Integer] := Catch[Module[{syms, points, verdicts},
   syms = Complement[Cases[{expr}, s_Symbol /; Context[s] =!= "System`", {0, Infinity}], {ep}];
   points = If[syms === {}, {{}}, {Thread[syms -> Take[Join[{1/3, 2/7}, Range[Length[syms]]/(5 Length[syms] + 3)], Length[syms]]],
     Thread[syms -> Take[Join[{1/7, 3/11}, Range[Length[syms]]/(7 Length[syms] + 2)], Length[syms]]]}];
   verdicts = Map[Function[pt, Module[{e1 = expr /. pt, r1 = Expand[Normal[res] /. pt], sing, rho, low, high, ks, c1, c2, got},
       sing = Global`mbeHypExpSingularities[e1, ep];
       If[sing === None, Throw[None, "mbeHypExpCheck"]];
       rho = 2^Floor[Log2[N[First[sing]/4, 30]]];
       {low, high} = If[r1 === 0, {0, 0}, {Exponent[r1, ep, Min], Exponent[r1, ep]}];
       If[! IntegerQ[low] || ! IntegerQ[high] || ! PolynomialQ[Expand[r1 ep^(-Min[0, low])], ep], Throw[None, "mbeHypExpCheck"]];
       ks = Range[Min[low, -Max[6, Last[sing] + 2]], Max[depth, high]];
       c1 = Global`mbeHypExpCauchy[e1, ep, rho, 64, ks];
       c2 = Global`mbeHypExpCauchy[e1, ep, rho/2, 64, ks];
       If[c1 === None || c2 === None, Throw[None, "mbeHypExpCheck"]];
       got = Quiet[Map[N[Coefficient[r1, ep, #], 40] &, ks]];
       If[! VectorQ[got, NumberQ], Throw[None, "mbeHypExpCheck"]];
       MapThread[Function[{k, a, b, ea, eb, g},
           Module[{ca = SetPrecision[a, Infinity], tol, err},
             tol = N[10^-12 Abs[ca] + 10^-30 c1[[3]] rho^(-k), 20];
             err = N[Abs[ca - SetPrecision[b, Infinity]] + ea + eb + Global`mbeHypExpError[g], 20];
             If[! TrueQ[err <= tol/100], Throw[None, "mbeHypExpCheck"]];
             TrueQ[N[Abs[SetPrecision[g, Infinity] - ca], 20] <= tol]]],
         {ks, c1[[1]], c2[[1]], c1[[2]], c2[[2]], got}]]], points];
   AllTrue[Flatten[verdicts], TrueQ]], "mbeHypExpCheck"];
Global`mbeHypExpWrapReliability[] := If[DownValues[HypExp`HypExp] === {} || TrueQ[Global`$mbeHypExpReliabilityWrapped], False,
   Global`$mbeHypExpReliabilityWrapped = True;
   With[{prot = MemberQ[Attributes[HypExp`HypExp], Protected]},
     If[prot, Unprotect[HypExp`HypExp]];
     DownValues[HypExp`HypExp] = Prepend[DownValues[HypExp`HypExp],
       HoldPattern[HypExp`HypExp[expr_, ep_, rest___]] :> Block[{Global`$mbeHypExpReliabilityInside = True},
         With[{r = HypExp`HypExp[expr, ep, rest]},
           Which[
             ! FreeQ[r, HypExp`$HypExpFailed], $Failed,
             Global`mbeHypExpUnreliableQ[expr, ep] && ! MatchQ[{rest}, {_Integer}], $Failed,
             Global`mbeHypExpUnreliableQ[expr, ep] && ! TrueQ[Quiet[Global`mbeHypExpCheck[expr, ep, r, rest]]], $Failed,
             True, r]]] /;
         ! TrueQ[Global`$mbeHypExpReliabilityInside]];
     If[prot, Protect[HypExp`HypExp]]];
   True];

(* wraps what is loaded; takes the reference values the first time, and again when HypExp has just been loaded
   (its loading sets two HPL switches).  Safe to call any number of times. *)
Global`mbeFlagGuardInstall[] := Module[{new = {}},
   If[MemberQ[$Packages, "HypExp`"],
     Global`mbeHypExpWrapReliability[];
     new = Select[Global`mbeFlagGuardWrap /@ {HypExp`HypExp, HypExp`HypExpInt, HypExp`Private`HaHypExpAlg,
         HypExp`Private`MyHypExpansion2, HypExp`Private`HaHypExpAtOneNonCrit, HypExp`Private`Tobias}, TrueQ]];
   If[! ListQ[Global`$mbeFlagGuardBaseline] || new =!= {}, Global`$mbeFlagGuardBaseline = Global`mbeFlagGuardCurrent[]];
   Global`$mbeFlagGuardInstalled = True;
   Length[new]];

(* the core loads HypExp on demand through this routine; afterwards the guard completes its installation *)
If[DownValues[MBAnalytica`SymbolicInt`Private`mbeEnsureHypExp] =!= {} && ! TrueQ[Global`$mbeFlagGuardEnsureWrapped],
  Global`$mbeFlagGuardEnsureWrapped = True;
  DownValues[MBAnalytica`SymbolicInt`Private`mbeEnsureHypExp] = Prepend[DownValues[MBAnalytica`SymbolicInt`Private`mbeEnsureHypExp],
    HoldPattern[MBAnalytica`SymbolicInt`Private`mbeEnsureHypExp[]] :>
      Block[{Global`$mbeFlagGuardEnsureInside = True},
        With[{r = MBAnalytica`SymbolicInt`Private`mbeEnsureHypExp[]}, Global`mbeFlagGuardInstall[]; r]] /;
        ! TrueQ[Global`$mbeFlagGuardEnsureInside]]];

With[{n = Global`mbeFlagGuardInstall[]},
  If[! TrueQ[Global`$mbeFlagGuardQuiet],
    Print["[mbeFlagGuard] package switches guarded against interrupted calls (",
      Count[Global`$mbeFlagGuardBaseline, _?(Global`mbeFlagGuardValueQ)], " switches; ", n, " HypExp routines wrapped",
      If[MemberQ[$Packages, "HypExp`"], "", "; HypExp not loaded yet"], ")."]]];
