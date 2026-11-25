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
   lower one, unless its coefficients agree with a Cauchy integral on a circle in the regulator, at two exact values of
   any other symbol (1/3 and 2/7, then 1/7 and 3/11).  A function of this class that cannot be checked (a divergent sum
   at the argument 1, a value that is no number) is refused.  The refusal is $Failed, which every caller treats as a block
   it could not expand *)
Global`mbeHypExpParameters[expr_] := Join[
   Cases[{expr}, HypergeometricPFQ[n_List, d_List, z_] :> {n, d, z}, {0, Infinity}],
   Cases[{expr}, Hypergeometric2F1[a_, b_, c_, z_] :> {{a, b}, {c}, z}, {0, Infinity}]];
Global`mbeHypExpUnreliableQ[expr_, ep_] := AnyTrue[Global`mbeHypExpParameters[expr], Function[nd,
   Module[{n0 = nd[[1]] /. ep -> 0, d0 = nd[[2]] /. ep -> 0},
     (AnyTrue[n0, NumericQ[#] && TrueQ[# < 0] && ! IntegerQ[#] &] && AnyTrue[d0, IntegerQ]) ||
       IntersectingQ[Expand[nd[[1]]], Expand[nd[[2]]]]]]];
(* the radius of the circle: a quarter of the distance to the nearest other singularity in ep of the lower parameters
   (poles at nonpositive integers) and, at the argument 1, to the boundary of convergence; None when the sum at the
   argument 1 does not converge at ep = 0 *)
Global`mbeHypExpRadius[pars_List, ep_] := Module[{dist = {1/10}, ok = True},
   Do[Module[{den = pd[[2]], num = pd[[1]], z0 = pd[[3]], exc, e0, k},
       Do[With[{c0 = d /. ep -> 0, kk = Coefficient[Expand[d], ep]},
           If[NumericQ[c0] && NumericQ[kk] && kk != 0,
             AppendTo[dist, Min[Map[If[# == 0, Infinity, Abs[#]] &, Table[(-n - c0)/kk, {n, 0, 12}]]]]]], {d, den}];
       If[TrueQ[z0 == 1],
         exc = Expand[Total[den] - Total[num]]; e0 = exc /. ep -> 0; k = Coefficient[exc, ep];
         Which[! NumericQ[e0] || ! TrueQ[e0 > 0], ok = False,
           NumericQ[k] && k != 0, AppendTo[dist, e0/Abs[k]]]]],
     {pd, pars}];
   If[ok, Min[dist]/4, None]];
(* True when the expansion agrees with the Cauchy integral at both points, False when it disagrees, None when no check
   is possible *)
Global`mbeHypExpCheck[expr_, ep_, res_, depth_Integer] := Catch[Module[{syms, points, verdicts},
   syms = Complement[Cases[{expr}, s_Symbol /; Context[s] =!= "System`", {0, Infinity}], {ep}];
   points = If[syms === {}, {{}}, {Thread[syms -> Take[Join[{1/3, 2/7}, Range[Length[syms]]/(5 Length[syms] + 3)], Length[syms]]],
     Thread[syms -> Take[Join[{1/7, 3/11}, Range[Length[syms]]/(7 Length[syms] + 2)], Length[syms]]]}];
   verdicts = Map[Function[pt, Module[{e1 = expr /. pt, r1 = Expand[Normal[res] /. pt], rad, nodes, vals, refc, got},
       rad = Global`mbeHypExpRadius[Global`mbeHypExpParameters[e1], ep];
       If[rad === None, Throw[None, "mbeHypExpCheck"]];
       nodes = Table[rad Exp[2 Pi I j/64], {j, 0, 63}];
       vals = Quiet[Map[N[e1 /. ep -> #, 60] &, nodes]];
       If[! VectorQ[vals, NumberQ], Throw[None, "mbeHypExpCheck"]];
       refc = Table[Total[vals nodes^(-k)]/64, {k, -6, depth}];
       got = Quiet[Table[N[Coefficient[r1, ep, k], 40], {k, -6, depth}]];
       If[! VectorQ[got, NumberQ], Throw[None, "mbeHypExpCheck"]];
       TrueQ[Max[Abs[got - refc]] <= 10^-12 Max[1, Max[Abs[refc]]]]]], points];
   AllTrue[verdicts, TrueQ]], "mbeHypExpCheck"];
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
