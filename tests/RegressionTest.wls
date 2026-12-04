#!/usr/bin/env wolframscript
(* ::Package:: *)
(* MBAnalytica regression tests for the defects found in the audit of 2026-11-09 (make regression).  Every test asserts
   an exact mathematical result or a controlled refusal; numbers only ever enter as an additional check.  The package of
   this folder is loaded, with an empty cache folder of its own.  One line PASS or FAIL per test, and the exit code is
   0 only when every test ran and passed. *)

SetOptions[$Output, PageWidth -> Infinity];
$HistoryLength = 0;
TestRoot = ParentDirectory[DirectoryName[ExpandFileName[First[Select[Join[$ScriptCommandLine, {$InputFileName}],
  StringQ[#] && StringEndsQ[#, "RegressionTest.wls"] &]]]]];
Global`$KernelLaunch = 2;
Global`$MBAnalyticaCacheDirectory = CreateDirectory[];
Get[FileNameJoin[{TestRoot, "MBAnalytica.wl"}]];
Print["MBAnalytica ", $MBAnalyticaVersion, " from ", $MBAnalyticaDirectory, ", methods ", $MBAnalyticaMethods];

TestResults = {};
SetAttributes[Check1, HoldRest];
Check1[Name_String, Test_] := Module[{T0 = AbsoluteTime[], Ok},
  Ok = TrueQ[Quiet[TimeConstrained[Test, 1800, False]]];
  AppendTo[TestResults, Name -> Ok];
  Print[If[Ok, "  PASS  ", "  FAIL  "], Name, "  (", Round[AbsoluteTime[] - T0], " s)"]];
Methods1 = $MBAnalyticaMethods;
MethodQ[M_] := MemberQ[Methods1, M];


(* 1. SymbolicSum grouped numerically equal but different integrals: (1/2)^z and (1/2 + 10^-14)^z *)
Check1["structures grouped by identity, not by value",
  MBEvaluate[Gamma[-z] Gamma[1 + z] ((1/2)^z - (1/2 + 10^-14)^z)/10^-14, {ep, 0}, Method -> "SymbolicSum", Complex -> True] ===
    200000000000000/450000000000003];

(* 2. user symbols named like the constants of the dependencies stay what they are, with every method *)
BarnesKernel = Gamma[-z] Gamma[1 - z] Gamma[1 + z]^2;
Do[With[{Par = Symbol["Global`" <> Name]},
    Check1["parameter " <> Name <> " with SymbolicSum",
      MBEvaluate[Par BarnesKernel, {ep, 0}, Method -> "SymbolicSum", Complex -> True] === Par/2]],
  {Name, {"x", "z2", "z3", "z5", "ln2", "li4half", "Log2", "et1", "S", "H"}}];
Do[If[MethodQ[M],
    Check1["parameter z2 with " <> M, Simplify[MBEvaluate[Global`z2 BarnesKernel, {ep, 0}, Method -> M, Complex -> True] - Global`z2/2] === 0];
    Check1["kinematic variable z3 with " <> M,
      Simplify[MBEvaluate[Gamma[-z] Gamma[1 + z] Global`z3^z, {ep, 0}, Method -> M] - 1/(1 + Global`z3), 0 < Global`z3 < 1] === 0]],
  {M, {"ExpandInt", "Subtraction"}}];
Check1["kinematic variable z3 with SymbolicSum",
  Simplify[MBEvaluate[Gamma[-z] Gamma[1 + z] Global`z3^z, {ep, 0}, Method -> "SymbolicSum"] - 1/(1 + Global`z3), 0 < Global`z3 < 1] === 0];

(* 8. a result returned with the convergence region of its series keeps every order: Coefficient took the
   ConditionalExpression as a single term, so that 1/ep got the coefficient 0 and the whole result became the
   coefficient of ep^0, which the regulator check then omitted (the one-mass angular integral of Examples.nb) *)
I111m = 2^(-1 + 2 ep) Pi^ep Gamma[1 - 2 ep]/Gamma[1 - ep] 2^(-1 - 2 ep) Pi^(1 - ep)/Gamma[-1 - 2 ep] Gamma[-z11] Gamma[-z12]*
  Gamma[-z13] Gamma[-z23] Gamma[1 + 2 z11 + z12 + z13] Gamma[1 + z12 + z23] Gamma[1 + z13 + z23]*
  Gamma[-2 - ep - z11 - z12 - z13 - z23] v11^z11 v12^z12 v13^z13 v23^z23;
Check1["SymbolicSum result with a condition keeps every order", With[{R = MBEvaluate[I111m, {ep, 0}, Method -> "SymbolicSum"]},
  Head[R] === ConditionalExpression &&
    Simplify[Coefficient[Expand[First[R]], ep, -1] + Pi (v12 + v13)/(4 v12 v13 v23)] === 0 &&
    FreeQ[Coefficient[Expand[First[R]], ep, 0], ep] && ! FreeQ[Coefficient[Expand[First[R]], ep, 0], Log]]];


(* 4. an exact half-integer order is refused with a message, a regulated one is not *)
Check1["CosmoTreeMB refuses nu = 3/2", CosmoTreeMB[{{1, 2}}, {3, 3}, {3/2}, "Point" -> {{3, 4}, {1}}] === $Failed];
Check1["CosmoTreeMB refuses nu = 5/2", CosmoTreeMB[{{1, 2}}, {3, 3}, {5/2}, "Point" -> {{3, 4}, {1}}] === $Failed];
Check1["CosmoTreeMB refuses nu = 3/2 with LightSplit",
  CosmoTreeMB[{{1, 2}}, {3, 3}, {3/2}, "Point" -> {{3, 4}, {1}}, "LightSplit" -> True] === $Failed];
Check1["CosmoTreeMB refuses a K leg of order 3/2",
  CosmoTreeMB[{{1, 2}}, {2, 1/2}, {1/2}, "Energies" -> {{k2, k3}, {k3}}, "KLegs" -> {{1, k1, 3/2}}, "Point" -> {{9/10, 4/5}, {4/5}, {1}}] === $Failed];
Check1["CosmoTreeMB keeps nu = 3/2 - eps", With[{R = CosmoTreeMB[{{1, 2}}, {3, 3}, {3/2 - ep}, "Point" -> {{3, 4}, {1}}, "LightSplit" -> True]},
  ListQ[R] && R =!= {} && AllTrue[R, AssociationQ[#] && ! PossibleZeroQ[#["Integrand"]] &]]];
Check1["CosmoTreeMB keeps nu = 1/2", With[{R = CosmoTreeMB[{{1, 2}}, {1, 1}, {1/2}, "Point" -> {{3, 4}, {1}}]},
  ListQ[R] && Length[R] === 2 && AllTrue[R, ! PossibleZeroQ[#["Integrand"]] &]]];

(* 5. values of notebook symbols are neither used nor changed *)
Reference5 = CosmoTreeMB[{{1, 2}}, {1, 1}, {1/2}, "Point" -> {{3, 4}, {1}}];
(* the comparison with the reference is made outside the Block, where u1 has no value *)
Run5 = Block[{Global`u1 = 2}, {CosmoTreeMB[{{1, 2}}, {1, 1}, {1/2}, "Point" -> {{3, 4}, {1}}], Global`u1 === 2}];
Check1["CosmoTreeMB with u1 = 2", With[{R = First[Run5]},
  Last[Run5] && ListQ[R] && FreeQ[R[[All, "Integrand"]], 2^_] && FreeQ[R[[All, "Variables", All, 1]], 2] &&
    (* the same integrand, with the renamed variable *)
    (R[[1, "Integrand"]] /. Thread[R[[1, "Variables", All, 1]] -> Reference5[[1, "Variables", All, 1]]]) === Reference5[[1, "Integrand"]]]];
Check1["CosmoTreeMB with z1 = 2", Block[{Global`z1 = 2}, With[{R = CosmoTreeMB[{{1, 2}}, {1, 1}, {1/2}, "Point" -> {{3, 4}, {1}}]},
  Global`z1 === 2 && ListQ[R] && FreeQ[R[[All, "Integrand"]], ComplexInfinity | Indeterminate] && ! MemberQ[R[[All, "Integrand"]], 0]]]];

(* 7. the endpoint series of SymbolicSum *)
Check1["H(-1; t) series", Expand[MBAnalytica`SymbolicSum`Private`HPLSeries[{-1}, 3, t, L]] === t - t^2/2 + t^3/3];
Check1["H(2; t) series", Expand[MBAnalytica`SymbolicSum`Private`HPLSeries[{2}, 3, t, L] - Normal[Series[-Log[1 - t/2], {t, 0, 3}]]] === 0];
Check1["limit with a fourth-order pole", With[{Y = MBAnalytica`SymbolicSum`Private`MBCHVarY},
  MBAnalytica`SymbolicSum`Private`LimitToOne[(Log[Y] + (1 - Y) + (1 - Y)^2/2 + (1 - Y)^3/3)/(1 - Y)^4] === -1/4]];
Check1["pole order of a product", With[{Y = MBAnalytica`SymbolicSum`Private`MBCHVarY},
  MBAnalytica`SymbolicSum`Private`PoleOrderAtOne[1/((1 - Y)^2 (1 - Y^2)^2)] === 4]];

(* 8. a coefficient must be free of the regulator and of unfinished series, integrals and limits *)
NotEvaluatedQ[C1_] := Head[C1] === MBAnalytica`Private`NotEvaluated;
Check1["output gate: SeriesData", NotEvaluatedQ[MBAnalytica`Private`CheckOutputClass[SeriesData[e, 0, {1, 2}, 0, 2, 1], "test", {}, e]]];
Check1["output gate: regulator", NotEvaluatedQ[MBAnalytica`Private`CheckOutputClass[Re[Gamma[e]] + 1, "test", {}, e]]];
Check1["output gate: Inactive[Integrate]", NotEvaluatedQ[MBAnalytica`Private`CheckOutputClass[Inactive[Integrate][1/(1 + x^2), {x, 0, 1}], "test", {}, e]]];
Check1["output gate: an MPL coefficient", MBAnalytica`Private`CheckOutputClass[Zeta[3] + Log[x] PolyLogTools`G[0, 1, x], "test", {x}, e] ===
  Zeta[3] + Log[x] PolyLogTools`G[0, 1, x]];

(* 12. the Perl fallback of timeout kills the whole process tree *)
If[StringQ[MBAnalytica`Portable`Private`FindCommand["perl"]],
  Check1["Perl timeout supervisor", Module[{Dir = CreateDirectory[], PidFile, Res, Child},
    PidFile = FileNameJoin[{Dir, "child"}];
    Res = RunProcess[Join[{MBAnalytica`Portable`Private`FindCommand["perl"], "-e", MBAnalytica`Portable`Private`PerlSupervisor, "2"},
      {"/bin/sh", "-c", "sleep 60 & echo $! > '" <> PidFile <> "'; sleep 60"}]];
    Pause[1];
    Child = Quiet[ToExpression[StringTrim[Import[PidFile, "Text"]]]];
    Res["ExitCode"] === 124 && IntegerQ[Child] && RunProcess[{"kill", "-0", ToString[Child]}, "ExitCode"] =!= 0]]];

(* the review of a6af3be (2026-11-10) *)
(* R1. the private names of the symbol protection are fresh: a user symbol of the same name, or one with a value, is
   neither merged with a protected parameter nor read *)
Check1["private name taken by a user symbol",
  Simplify[MBEvaluate[(Global`z2 + Global`mbaUserSymbol0001) BarnesKernel, {ep, 0}, Method -> "SymbolicSum", Complex -> True] -
    (Global`z2 + Global`mbaUserSymbol0001)/2] === 0];
Check1["private name with a value", Block[{Global`mbaUserSymbol0001 = 7},
  MBEvaluate[Global`z2 BarnesKernel, {ep, 0}, Method -> "SymbolicSum", Complex -> True] === Global`z2/2]];
Check1["two protected parameters", Simplify[MBEvaluate[(Global`z2 + 2 Global`ln2) BarnesKernel, {ep, 0}, Method -> "SymbolicSum",
  Complex -> True] - (Global`z2 + 2 Global`ln2)/2] === 0];
(* the review of e4f55bd: the private names are kept and used again, so that the memo of the leading pole does not grow
   under removed names *)
Check1["private names used again, no memo growth", Module[{Names1, Memo1},
  MBEvaluate[Global`z2 BarnesKernel, {ep, 0}, Method -> "SymbolicSum", Complex -> True];
  Names1 = Names["Global`mbaUserSymbol*"];
  Memo1 = Length[DownValues[MBAnalytica`Private`LeadingPole]];
  Do[MBEvaluate[Global`z2 BarnesKernel, {ep, 0}, Method -> "SymbolicSum", Complex -> True], {3}];
  Names["Global`mbaUserSymbol*"] === Names1 && Length[DownValues[MBAnalytica`Private`LeadingPole]] === Memo1 &&
    StringFreeQ[ToString[DownValues[MBAnalytica`Private`LeadingPole], InputForm], "Removed"]]];

(* R2. an inexact order is refused: 0.5 and 1.5 passed the exact checks and gave zero integrands *)
Do[Check1["CosmoTreeMB refuses the inexact order " <> ToString[Nu, InputForm],
    CosmoTreeMB[{{1, 2}}, {1, 1}, {Nu}, "Point" -> {{3, 4}, {1}}] === $Failed],
  {Nu, {0.5, 1.5, N[1/2, 30], 0.5 - ep}}];
Check1["CosmoTreeMB refuses a K leg of order 1.5",
  CosmoTreeMB[{{1, 2}}, {2, 1/2}, {1/2}, "Energies" -> {{k2, k3}, {k3}}, "KLegs" -> {{1, k1, 1.5}}, "Point" -> {{9/10, 4/5}, {4/5}, {1}}] === $Failed];

(* R3. an output name never denotes two things *)
Check1["CosmoTreeMB refuses the variable name z",
  CosmoTreeMB[{{1, 2}}, {1, 1}, {1/2}, "Point" -> {{3, 4}, {1}}, "VariableName" -> "z"] === $Failed];
Check1["CosmoTreeMB refuses energies named u1, u2",
  CosmoTreeMB[{{1, 2}}, {1, 1}, {1/2}, "Energies" -> {{u1, u2}, {u3}}, "Point" -> {{3, 4}, {1}}] === $Failed];
Check1["CosmoTreeMB with energies u1, u2 and the variable name v", With[{R = CosmoTreeMB[{{1, 2}}, {1, 1}, {1/2},
    "Energies" -> {{u1, u2}, {u3}}, "Point" -> {{3, 4}, {1}}, "VariableName" -> "v"]},
  ListQ[R] && Length[R] === 2 && Sort[R[[1, "Variables", All, 1]]] === {Global`v1, Global`v2} &&
    (R[[1, "Integrand"]] /. Thread[R[[1, "Variables", All, 1]] -> Reference5[[1, "Variables", All, 1]]]) === Reference5[[1, "Integrand"]]]];

(* R4. the depth of the endpoint expansion comes from the functions, not from their sum at 1 *)
Check1["limit with cancelling functions", With[{Y = MBAnalytica`SymbolicSum`Private`MBCHVarY},
  MBAnalytica`SymbolicSum`Private`LimitToOne[(HarmonicSums`H[1, 2, 3, 4, 1 - Y] - HarmonicSums`H[1, 2, 3, 5, 1 - Y])/(1 - Y)^4] === 1/2880]];

(* R5. a coefficient is taken only from a Laurent polynomial in the regulator *)
Check1["Laurent guard: Gamma[ep]", NotEvaluatedQ[MBAnalytica`Private`LaurentCoefficient[Gamma[ep], ep, 1, "test"]]];
Check1["Laurent guard: 1/ep + Gamma[ep]", NotEvaluatedQ[MBAnalytica`Private`LaurentCoefficient[1/ep + Gamma[ep], ep, -1, "test"]]];
Check1["Laurent guard: a Laurent polynomial", MBAnalytica`Private`LaurentCoefficient[1/ep^2 + 3 - Log[2] ep, ep, 1, "test"] === -Log[2]];

(* R6b. the exact Taylor check of the one-fold series, once per call: Sum_n (-x)^n/(n + e) *)
Check1["one-fold series through e^3", Block[{MBAnalytica`OneFoldHyp`OneFoldHypDomain = 0 < x < 1},
  MBAnalytica`OneFoldHyp`OneFoldHypExpand[Gamma[-z] Gamma[1 + z] Gamma[e + z]/Gamma[1 + e + z] x^z, e, {-1, 3}]] ===
  <|-1 -> 1, 0 -> -PolyLogTools`G[1, -x], 1 -> PolyLogTools`G[0, 1, -x], 2 -> -PolyLogTools`G[0, 0, 1, -x], 3 -> PolyLogTools`G[0, 0, 0, 1, -x]|>];

(* perf C of the review: the scan of the System symbols is kept under a hash of their rules, and a rule of the summation
   packages added or removed afterwards is seen *)
Check1["rule scan kept and renewed", Module[{First1, Second1, Added, Removed, T1, T2},
  {T1, First1} = AbsoluteTiming[MBAnalytica`Private`SymbolicSumRules[]];
  {T2, Second1} = AbsoluteTiming[MBAnalytica`Private`SymbolicSumRules[]];
  Unprotect[System`Erfc];
  System`Erfc[HarmonicSums`Private`mbaRegressionProbe] := 1;
  Added = MBAnalytica`Private`SymbolicSumRules[];
  System`Erfc[HarmonicSums`Private`mbaRegressionProbe] =.;
  Protect[System`Erfc];
  Removed = MBAnalytica`Private`SymbolicSumRules[];
  First1 =!= <||> && Second1 === First1 && KeyExistsQ[Added, "Erfc"] && ! KeyExistsQ[First1, "Erfc"] && Removed === First1]];

(* R7. the Perl supervisor waits for its limit on a high-resolution clock and cleans up when it is stopped *)
If[StringQ[MBAnalytica`Portable`Private`FindCommand["perl"]],
  Check1["Perl supervisor keeps a command within its limit", Count[Table[RunProcess[{MBAnalytica`Portable`Private`FindCommand["perl"], "-e",
    MBAnalytica`Portable`Private`PerlSupervisor, "1", "/bin/sh", "-c", "sleep 0.5"}, "ExitCode"], {6}], 0] === 6];
  Check1["Perl supervisor stopped by TERM", Module[{Dir = CreateDirectory[], PidFile, P, Child},
    PidFile = FileNameJoin[{Dir, "child"}];
    P = StartProcess[{MBAnalytica`Portable`Private`FindCommand["perl"], "-e", MBAnalytica`Portable`Private`PerlSupervisor, "30",
      "/bin/sh", "-c", "sleep 60 & echo $! > '" <> PidFile <> "'; sleep 60"}];
    Pause[1.5];
    RunProcess[{"kill", "-TERM", ToString[P["PID"]]}];
    Pause[1.5];
    Child = Quiet[ToExpression[StringTrim[Import[PidFile, "Text"]]]];
    IntegerQ[Child] && RunProcess[{"kill", "-0", ToString[Child]}, "ExitCode"] =!= 0]];
  (* an aborted RunProcess kills the supervisor's group with KILL; its watcher then kills the command's group *)
  Check1["Perl supervisor of an aborted RunProcess", Module[{Dir = CreateDirectory[], ShFile, PidFile, R, Sh, Child},
    ShFile = FileNameJoin[{Dir, "sh"}];
    PidFile = FileNameJoin[{Dir, "child"}];
    R = TimeConstrained[RunProcess[{MBAnalytica`Portable`Private`FindCommand["perl"], "-e", MBAnalytica`Portable`Private`PerlSupervisor, "30",
      "/bin/sh", "-c", "echo $$ > '" <> ShFile <> "'; sleep 60 & echo $! > '" <> PidFile <> "'; sleep 60"}], 2, "aborted"];
    Pause[2];
    Sh = Quiet[ToExpression[StringTrim[Import[ShFile, "Text"]]]];
    Child = Quiet[ToExpression[StringTrim[Import[PidFile, "Text"]]]];
    R === "aborted" && IntegerQ[Sh] && IntegerQ[Child] && RunProcess[{"kill", "-0", ToString[Sh]}, "ExitCode"] =!= 0 &&
      RunProcess[{"kill", "-0", ToString[Child]}, "ExitCode"] =!= 0]]];

(* the review of e4f55bd (2026-11-10) *)
(* R3.1 a negative base is the principal power.  On a domain where it is negative (ParameterAssumptions -> 0 < x < 1) it is
   solved with a positive phase and continued to Exp[I Pi]; positive bases as before; a base of no fixed sign there, or
   a complex one, is refused *)
Value1[R_] := If[Head[R] === ConditionalExpression, First[R], R];
If[MethodQ["SymbolicSum"],
  Check1["negative base: the full complex value", FullSimplify[Value1[MBEvaluate[I BarnesKernel (-2 x)^z, {ep, 0},
    Method -> "SymbolicSum", BarnesReduce -> False, Complex -> True, ParameterAssumptions -> 0 < x < 1]] -
      (2 Pi x + I (1 + 2 x - 2 x Log[2 x]))/(1 + 2 x)^2, 0 < x < 1] === 0];
  Check1["negative base: the real part", FullSimplify[Value1[MBEvaluate[I BarnesKernel (-2 x)^z, {ep, 0}, Method -> "SymbolicSum",
    BarnesReduce -> False, ParameterAssumptions -> 0 < x < 1]] - 2 Pi x/(1 + 2 x)^2, 0 < x < 1] === 0];
  Check1["negative base: the inverse power", With[{X = -2 x, LX = Log[2 x] + I Pi}, FullSimplify[Value1[MBEvaluate[I BarnesKernel (-2 x)^(-z),
    {ep, 0}, Method -> "SymbolicSum", BarnesReduce -> False, Complex -> True, ParameterAssumptions -> 0 < x < 1]] -
      I (X^2 - X - X LX)/(X - 1)^2, 0 < x < 1] === 0]];
  (* the principal power on the negative axis is the limit from above: the contour integral with Log of the base at
     Log[3/2] + I Pi agrees, the one with Log[3/2] - I Pi (the limit from below) differs by 12 Pi/25 *)
  Check1["negative base: the limit from above, not from below", Module[{V, Contours},
    V = N[Value1[MBEvaluate[I BarnesKernel (-2 x)^z, {ep, 0}, Method -> "SymbolicSum", BarnesReduce -> False, Complex -> True,
      ParameterAssumptions -> 0 < x < 1]] /. x -> 3/4, 25];
    Contours = Map[Function[LB, NIntegrate[Evaluate[I BarnesKernel Exp[z LB] /. z -> -1/2 + I t], {t, -60, 60}, WorkingPrecision -> 30]/(2 Pi)],
      {Log[3/2] + I Pi, Log[3/2] - I Pi}];
    Abs[V - Contours[[1]]] < 10^-12 && Abs[Abs[V - Contours[[2]]] - 12 Pi/25] < 10^-12]];
  (* at the probe x = 1/2 the base -2 x sits on the boundary of both charts: the analytic regulator gives the value on
     the whole domain, and without it the charts are summed at probes on either side, a value with its region *)
  Check1["negative base without the analytic regulator", Module[{R},
    MBAnalytica`SymbolicSum`Private`ClearSolveCaches[];
    R = Block[{MBAnalytica`SymbolicSum`Private`MBCHRegSlots = 0}, MBEvaluate[I BarnesKernel (-2 x)^z, {ep, 0},
      Method -> "SymbolicSum", BarnesReduce -> False, Complex -> True, ParameterAssumptions -> 0 < x < 1]];
    MBAnalytica`SymbolicSum`Private`ClearSolveCaches[];
    R =!= 0 && FullSimplify[Value1[R] - (2 Pi x + I (1 + 2 x - 2 x Log[2 x]))/(1 + 2 x)^2,
      If[Head[R] === ConditionalExpression, R[[2]], True] && 0 < x < 1] === 0]];
  Check1["negative base -x/3 (its charts converge at the probe)", With[{X = -x/3}, FullSimplify[Value1[MBEvaluate[I BarnesKernel (-x/3)^z,
    {ep, 0}, Method -> "SymbolicSum", BarnesReduce -> False, Complex -> True, ParameterAssumptions -> 0 < x < 1]] -
      I (1 - X + X (Log[x/3] + I Pi))/(1 - X)^2, 0 < x < 1] === 0]];
  Check1["positive bases as before, Log[2] not ln2", With[{R = MBEvaluate[I BarnesKernel (2 x)^z, {ep, 0}, Method -> "SymbolicSum",
      BarnesReduce -> False, Complex -> True]},
    FreeQ[R, Global`ln2] && FullSimplify[Value1[R] - I (1 - 2 x + 2 x Log[2 x])/(1 - 2 x)^2, 1/2 < x < 1] === 0 &&
      FullSimplify[MBEvaluate[I BarnesKernel (x/3)^z, {ep, 0}, Method -> "SymbolicSum", BarnesReduce -> False, Complex -> True] -
        I (1 - x/3 + x/3 Log[x/3])/(1 - x/3)^2, 0 < x < 1] === 0]];
  Check1["complex base refused", Check[MBEvaluate[I BarnesKernel (-2 x + I/10)^z, {ep, 0}, Method -> "SymbolicSum", Complex -> True,
    ParameterAssumptions -> 0 < x < 1]; False, True, MBEvaluate::open]];
  Check1["complex base: no real values make it positive", Check[MBEvaluate[I BarnesKernel (-2 x + I/10)^z, {ep, 0},
    Method -> "SymbolicSum", Complex -> True]; False, True, MBEvaluate::bases]];
  Check1["base of changing sign on the domain refused", Check[MBEvaluate[I BarnesKernel (1 - 2 x)^z, {ep, 0}, Method -> "SymbolicSum",
    Complex -> True, ParameterAssumptions -> 0 < x < 1]; False, True, MBEvaluate::open]];
  (* (-x)^z: a base that is no symbol, with -X = x below 1 (Mathematica writes (-x/2)^z as (-x)^z/2^z, two powers,
     which is outside the class) *)
  Check1["one-fold route: the negative base -x", Block[{MBAnalytica`OneFoldHyp`OneFoldHypDomain = 0 < x < 1 && 0 < y < 1},
    With[{A = MBAnalytica`OneFoldHyp`OneFoldHypExpand[
      Gamma[-z] Gamma[1 + z] Gamma[e + z]/Gamma[1 + e + z] (-x)^z, e, {-1, 1}],
      B = MBAnalytica`OneFoldHyp`OneFoldHypExpand[Gamma[-z] Gamma[1 + z] Gamma[e + z]/Gamma[1 + e + z] y^z, e, {-1, 1}] /. y -> -x},
    AssociationQ[A] && AssociationQ[B] && AllTrue[Keys[B], Simplify[A[#] - B[#]] === 0 &]]]];
  Check1["one-fold route refuses the argument 2 x", Block[{MBAnalytica`OneFoldHyp`OneFoldHypDomain = 0 < x < 1},
    MBAnalytica`OneFoldHyp`OneFoldHypExpand[Gamma[-z] Gamma[1 + z] Gamma[e + z]/Gamma[1 + e + z] (-2 x)^z, e, {-1, 1}]] === $Failed];
  (* R3.3 the defaults of SetOptions[MBEvaluate, ...] are read, an explicit option still wins, and the defaults return *)
  Check1["SetOptions of MBEvaluate", Module[{Saved = Options[MBEvaluate], A, B, C1},
    SetOptions[MBEvaluate, Complex -> True];
    A = MBEvaluate[I BarnesKernel, {ep, 0}, Method -> "SymbolicSum"];
    B = MBEvaluate[I BarnesKernel, {ep, 0}, Method -> "SymbolicSum", Complex -> False];
    SetOptions[MBEvaluate, Saved];
    C1 = MBEvaluate[I BarnesKernel, {ep, 0}, Method -> "SymbolicSum"];
    A === I/2 && B === 0 && C1 === 0 && Options[MBEvaluate] === Saved]];
  (* the names the methods give their own variables *)
  Check1["a parameter named like an integration variable", MBEvaluate[Global`MBSymbolicSumIntVar1 BarnesKernel, {ep, 0},
    Method -> "SymbolicSum", BarnesReduce -> False, Complex -> True] === Global`MBSymbolicSumIntVar1/2];
  Check1["a parameter named like the phase", MBEvaluate[Global`MBSymbolicSumPhase BarnesKernel, {ep, 0}, Method -> "SymbolicSum",
    Complex -> True] === Global`MBSymbolicSumPhase/2];
  (* R3.4 an H that is not real on the whole domain keeps its imaginary part in the real projection *)
  Check1["TidyResult of I H[1, 2 x] and I H[1, x/2]", Block[{MBAnalytica`SymbolicSum`Private`MBCHComplex = False,
      MBAnalytica`SymbolicSum`Private`MBCHScale = {x}, MBAnalytica`SymbolicSum`Private`MBCHDomain = 0 < x < 1},
    MBAnalytica`SymbolicSum`Private`TidyResult[I HarmonicSums`H[1, 2 x]] === -Im[HarmonicSums`H[1, 2 x]] &&
      MBAnalytica`SymbolicSum`Private`TidyResult[I HarmonicSums`H[1, x/2]] === 0]]];
(* G1. the general kinematics: with nothing assumed, the closed form is derived where every base lies in (0, 1) and holds
   where every base is positive.  It holds for every value, with the principal powers, when it is a rational function
   of the logarithms and powers of the bases, as the values of SymbolicSum below, and otherwise it carries the condition
   that every base is positive (review of 07d9877).  ParameterAssumptions restricts the variables, and Complex -> False
   takes the real part where the result holds *)
GeneralExact[X_] := I (1 - X + X Log[X])/(1 - X)^2;
GeneralAgreeQ[R_, Base_, Pts_] := FreeQ[R, ConditionalExpression] && AllTrue[Pts, Function[Pt,
  Abs[MBAnalytica`Private`NumericValue[R /. x -> Pt] - N[GeneralExact[Base /. x -> Pt], 20]] < 10^-12]];
(* every value that the result claims is exact: with a condition, the positivity of the base, exact inside and Undefined
   outside; without one, exact everywhere *)
ClaimedAgreeQ[R_, Base_, PtsIn_, PtsOut_] := Module[{Cond, Agree},
  Cond = If[Head[R] === ConditionalExpression, R[[2]], True];
  Agree[Pt_] := Abs[MBAnalytica`Private`NumericValue[R /. x -> Pt] - N[GeneralExact[Base /. x -> Pt], 20]] < 10^-12;
  (Cond === True || TrueQ[Reduce[Equivalent[Cond, Base > 0], x, Reals]]) && AllTrue[PtsIn, Agree] &&
    AllTrue[PtsOut, If[Cond === True, Agree[#], (R /. x -> #) === Undefined] &]];
If[MethodQ["SymbolicSum"],
  Check1["any x: a negative base with SymbolicSum", GeneralAgreeQ[MBEvaluate[I BarnesKernel (-2 x)^z, {ep, 0},
    Method -> "SymbolicSum", BarnesReduce -> False, Complex -> True], -2 x, {-1/4, 1/3, 3/4, 2}]];
  Check1["any x: a base of changing sign with SymbolicSum", GeneralAgreeQ[MBEvaluate[I BarnesKernel (1 - 2 x)^z, {ep, 0},
    Method -> "SymbolicSum", BarnesReduce -> False, Complex -> True], 1 - 2 x, {1/4, 3/4, -1}]];
  Check1["any x: no condition for the base 2 x with SymbolicSum", GeneralAgreeQ[MBEvaluate[I BarnesKernel (2 x)^z, {ep, 0},
    Method -> "SymbolicSum", BarnesReduce -> False, Complex -> True], 2 x, {1/4, 3/4, 2, -1}]]];
Do[If[MethodQ[M],
    Check1["a negative base with " <> M <> ": exact where it holds", ClaimedAgreeQ[MBEvaluate[I BarnesKernel (-2 x)^z,
      {ep, 0}, Method -> M, BarnesReduce -> False, Complex -> True], -2 x, {-1/4, -2}, {1/3, 2}]];
    Check1["a base of changing sign with " <> M <> ": exact where it holds", ClaimedAgreeQ[MBEvaluate[I BarnesKernel (1 - 2 x)^z,
      {ep, 0}, Method -> M, BarnesReduce -> False, Complex -> True], 1 - 2 x, {1/4, -1}, {3/4}]];
    Check1["the base 2 x with " <> M <> ": exact where it holds", ClaimedAgreeQ[MBEvaluate[I BarnesKernel (2 x)^z,
      {ep, 0}, Method -> M, BarnesReduce -> False, Complex -> True], 2 x, {1/4, 3/4, 2}, {-1}]]],
  {M, {"ExpandInt", "Subtraction"}}];
(* G3. independent powers keep their phases (review of 07d9877): Gamma[-s]^3 Gamma[1 + s]^3 times x^s y^s, (x y)^s,
   x^(2 s), (x^2)^s and x^-s against the contour integral with the principal powers on Re s = -1/2, at 40 digits.  Every
   value that a result claims is exact.  SymbolicSum writes these values in the logarithms of the bases, which hold for
   every value; at 07d9877 its Log[1/(x y)] gave Pi^2/4 at x = y = -1, where the integral is -3 Pi^2/4.  The G functions
   of ExpandInt and Subtraction carry the condition that every base is positive, and are Undefined at negative bases;
   at 07d9877 ExpandInt gave 5 Pi^2/4 for x^(2 s) at x = -1 *)
BranchKernel = Gamma[-s]^3 Gamma[1 + s]^3;
BranchContour[Pow_, Pt_] := BranchContour[Pow, Pt] = NIntegrate[Evaluate[(BranchKernel Pow) /. s -> -1/2 + I t /. Pt],
  {t, -Infinity, Infinity}, WorkingPrecision -> 40, PrecisionGoal -> 20, MaxRecursion -> 40]/(2 Pi);
BranchCases = {
  {x^s y^s, Exp[s (Log[x] + Log[y])], {{x -> -1, y -> -1}, {x -> -1, y -> 1/2}, {x -> -1/2, y -> -3}, {x -> 2, y -> 3}}},
  {(x y)^s, Exp[s Log[x y]], {{x -> -1, y -> -1}, {x -> -1, y -> 1/2}, {x -> 1/2, y -> 3}}},
  {x^(2 s), Exp[2 s Log[x]], {{x -> -1}, {x -> -1/2}, {x -> 3}}},
  {(x^2)^s, Exp[s Log[x^2]], {{x -> -1}, {x -> -1/2}, {x -> 1/3}}},
  {x^-s, Exp[-s Log[x]], {{x -> -2}, {x -> 1/3}, {x -> 4}}}};
(* at each point: True or False for a value of the result against the contour, Undefined where the result does not
   hold or has no value (a letter of a G function that is infinite there, such as 1/(x^2 - 1) at x = -1) *)
BranchClaimed[R_, Pow_, Pts_] := Map[Function[Pt, Module[{V = R /. Pt, Num},
  Num = If[V === Undefined, $Failed, Quiet[MBAnalytica`Private`NumericValue[V]]];
  Which[! NumberQ[Num], Undefined, Abs[Num - BranchContour[Pow, Pt]] < 10^-15, True, True, False]]], Pts];
Do[If[MethodQ[M], Do[With[{C1 = C2},
      Check1["phases of independent powers, " <> ToString[C1[[1]], InputForm] <> " with " <> M,
        Module[{R = MBEvaluate[BranchKernel C1[[1]], {ep, 0}, Method -> M, BarnesReduce -> False, Complex -> True], V},
          (* Subtraction refuses (x y)^s and (x^2)^s, which is no wrong value *)
          If[R === $Failed, M === "Subtraction" && MemberQ[{(x y)^s, (x^2)^s}, C1[[1]]],
            V = BranchClaimed[R, C1[[2]], C1[[3]]];
            ! MemberQ[V, False] && MemberQ[V, True] && If[M === "SymbolicSum", FreeQ[V, Undefined], True]]]]],
      {C2, BranchCases}]],
  {M, {"SymbolicSum", "ExpandInt", "Subtraction"}}];
If[MethodQ["SymbolicSum"],
  Check1["any x: the real part for every real x", With[{R = MBEvaluate[BarnesKernel (2 x)^z, {ep, 0}, Method -> "SymbolicSum",
      BarnesReduce -> False]},
    AllTrue[{-1/3, 1/4, 3/4, 2}, Abs[MBAnalytica`Private`NumericValue[R /. x -> #] - Re[N[GeneralExact[2 #]/I, 20]]] < 10^-12 &]]];
  Check1["any x: the real part on a given domain", With[{R = MBEvaluate[BarnesKernel (2 x)^z, {ep, 0}, Method -> "SymbolicSum",
      BarnesReduce -> False, ParameterAssumptions -> 0 < x < 1/2]},
    FreeQ[R, Abs | Re | Im] && FullSimplify[R - GeneralExact[2 x]/I, 0 < x < 1/2] === 0]];
  (* as for Assumptions: a list of conditions, lists in lists, and conditions on other symbols, which restrict nothing,
     so that one list serves integrals in different variables *)
  With[{Ref = MBEvaluate[BarnesKernel (2 x)^z, {ep, 0}, Method -> "SymbolicSum", BarnesReduce -> False,
      ParameterAssumptions -> 0 < x < 1/2],
    Free = MBEvaluate[BarnesKernel (2 x)^z, {ep, 0}, Method -> "SymbolicSum", BarnesReduce -> False]},
    Check1["a list of conditions, as for Assumptions", MBEvaluate[BarnesKernel (2 x)^z, {ep, 0}, Method -> "SymbolicSum",
      BarnesReduce -> False, ParameterAssumptions -> {0 < x, x < 1/2}] === Ref];
    Check1["lists in lists", MBEvaluate[BarnesKernel (2 x)^z, {ep, 0}, Method -> "SymbolicSum", BarnesReduce -> False,
      ParameterAssumptions -> {{0 < x < 1/2}}] === Ref];
    Check1["one list for integrals in different variables", MBEvaluate[BarnesKernel (2 x)^z, {ep, 0},
      Method -> "SymbolicSum", BarnesReduce -> False, ParameterAssumptions -> {0 < x < 1/2, 0 < Global`y < 1, ep > 0}] === Ref];
    Check1["a condition on another symbol restricts nothing", MBEvaluate[BarnesKernel (2 x)^z, {ep, 0},
      Method -> "SymbolicSum", BarnesReduce -> False, ParameterAssumptions -> Global`a > 0] === Free];
    Check1["Element[x, Reals] restricts nothing", MBEvaluate[BarnesKernel (2 x)^z, {ep, 0}, Method -> "SymbolicSum",
      BarnesReduce -> False, ParameterAssumptions -> Element[x, Reals]] === Free]];
  Check1["contradictory conditions on another symbol refused", Check[MBEvaluate[I BarnesKernel (2 x)^z, {ep, 0},
    Method -> "SymbolicSum", ParameterAssumptions -> {Global`a > 1, Global`a < 0}]; False, True, MBEvaluate::assum]];
  Check1["an empty domain refused", Check[MBEvaluate[I BarnesKernel (2 x)^z, {ep, 0}, Method -> "SymbolicSum",
    ParameterAssumptions -> x > 1 && x < 0]; False, True, MBEvaluate::assum]];
  Check1["bases that are never positive together", Check[MBEvaluate[Gamma[-z] Gamma[1 + z] x^z (-x)^ep, {ep, 0},
    Method -> "SymbolicSum"]; False, True, MBEvaluate::bases]]];
(* R4.2 the private names are free of the regulator and of the assumptions: an assumption on a symbol of the name that
   z2 gets restricted z2, and a regulator of that name became z2 (review of 07d9877) *)
If[MethodQ["SymbolicSum"],
  Check1["private name of a parameter in the assumptions", Module[{Alias, R1, R2},
    Alias = Last[First[MBAnalytica`Private`UserSymbolRules[Global`z2 BarnesKernel, Automatic, ep]]];
    MBEvaluate[Global`z2 BarnesKernel, {ep, 0}, Method -> "SymbolicSum", Complex -> True];
    R1 = MBEvaluate[I Log[1 - Global`z2] BarnesKernel, {ep, 0}, Method -> "SymbolicSum",
      ParameterAssumptions -> {Global`z2 > 0, Alias < 1}];
    R2 = MBEvaluate[Global`z2 BarnesKernel, {ep, 0}, Method -> "SymbolicSum", Complex -> True,
      ParameterAssumptions -> {Global`z2 > 1, Alias < 0}];
    Abs[N[R1 /. Global`z2 -> 2] + Pi/2] < 10^-12 && R2 === Global`z2/2]];
  Check1["private name of a parameter as the regulator", Module[{Alias},
    Alias = Last[First[MBAnalytica`Private`UserSymbolRules[Global`z2 BarnesKernel, Automatic, ep]]];
    MBEvaluate[Global`z2 BarnesKernel, {Alias, 0}, Method -> "SymbolicSum", Complex -> True] === Global`z2/2]];
  (* R4.5 the markers LinInf and sinf of EvaluateMultiSums as parameter names *)
  Check1["parameters named LinInf and sinf", MBEvaluate[Global`LinInf BarnesKernel, {ep, 0}, Method -> "SymbolicSum",
    Complex -> True] === Global`LinInf/2 && MBEvaluate[Global`sinf BarnesKernel, {ep, 0}, Method -> "SymbolicSum",
    Complex -> True] === Global`sinf/2];
  (* R4.3 the contour values and the solutions are kept per probe and domain: in one kernel the closed form 1/(1 + y) at
     the probe y = 1/3 was compared with the contour value 3/5 of the probe y = 2/3 of the previous call and refused *)
  Check1["a change of domain in one kernel", Block[{$ContextPath = MBAnalytica`Private`SymbolicSumContextPath,
      MBAnalytica`SymbolicSum`Private`MBCHVerifyDiff = True},
    AllTrue[{{0 < x < Global`y < 1, True}, {0 < Global`y < x < 1, False}, {0 < x < Global`y < 1, True}}, Function[A1,
      Simplify[MBAnalytica`SymbolicSum`MBCH2MPL[Gamma[-z] Gamma[1 + z] Global`y^z, {x, Global`y}, {ep, 0},
        Complex -> A1[[2]], "ParameterAssumptions" -> A1[[1]]] - 1/(1 + Global`y)] === 0]]]];
  (* R4.4 the points of a domain: exact points of a thin domain, and the tuples generated one at a time *)
  Check1["domain points of a thin domain", With[{P = MBAnalytica`SymbolicSum`Private`DomainPoints[
      0 < Global`u < 1 && 0 < Global`v < 1 && 0 < Global`u - Global`v < 1/10^6, {Global`u, Global`v}, 2]},
    P =!= {} && AllTrue[P, VectorQ[#, MatchQ[#, _Integer | _Rational] &] &&
      TrueQ[0 < #[[1]] < 1 && 0 < #[[2]] < 1 && 0 < #[[1]] - #[[2]] < 1/10^6] &]]];
  Check1["domain points of 18 variables", With[{Vs = Table[Symbol["Global`vv" <> ToString[K1]], {K1, 18}]},
    With[{Cond = (And @@ Map[0 < # < 1 &, Vs]) && Vs[[1]] > Vs[[2]]},
      First[AbsoluteTiming[MBAnalytica`SymbolicSum`Private`DomainPoints[Cond, Vs, 1]]] < 1 &&
        First[AbsoluteTiming[MBAnalytica`Private`DomainProbes[Cond, Vs]]] < 1 &&
        Length[MBAnalytica`Private`DomainProbes[Cond, Vs]] === 2]]];
  (* R4.6 the continuation along |P| = 1 needs the modulus of a complex coefficient: Log[1 + 2 I P] winds around 0 and
     was continued to Log[1 - 2 I] without its 2 Pi I; it is refused, and Log[1 + I P/2] keeps its principal value *)
  Check1["phase continuation with complex coefficients", Block[{MBAnalytica`SymbolicSum`Private`MBCHScale = {},
      MBAnalytica`SymbolicSum`Private`MBCHDomain = True, MBAnalytica`SymbolicSum`Private`MBCHPhaseRegion = True},
    MBAnalytica`SymbolicSum`Private`PhaseContinue[Log[1 + 2 I Global`MBSymbolicSumPhase]] === $Failed &&
      MBAnalytica`SymbolicSum`Private`PhaseContinue[PolyLog[2, 2 I Global`MBSymbolicSumPhase]] === $Failed &&
      MBAnalytica`SymbolicSum`Private`PhaseContinue[Log[1 + I/2 Global`MBSymbolicSumPhase]] === Log[1 - I/2] &&
      MBAnalytica`SymbolicSum`Private`PhaseContinue[PolyLog[2, I/2 Global`MBSymbolicSumPhase]] === PolyLog[2, -I/2]]]];
(* R5.1 a prefactor keeps the branch the user wrote: inside the methods Log[-x] became Log[x] + I Pi, exact on the
   derivation domain 0 < x < 1, and was continued to every x, I Pi at x = -1 where the integrand vanishes (review of
   5045340).  The references are independent: the Barnes integral of BarnesKernel is 1/2, and that of BarnesKernel x^z
   is (1 - x + x Log[x])/(1 - x)^2 *)
If[MethodQ["SymbolicSum"],
  Check1["prefactor Log[-x] keeps its branch", With[{R = MBEvaluate[Log[-x] x^ep BarnesKernel, {ep, 0}, Method -> "SymbolicSum",
      Complex -> True]},
    Simplify[R - Log[-x]/2] === 0 && (R /. x -> -1) === 0]];
  Check1["prefactor Log[-x], real part", With[{R = MBEvaluate[Log[-x] x^ep BarnesKernel, {ep, 1}, Method -> "SymbolicSum"]},
    FreeQ[R, ConditionalExpression] && (R /. x -> -1) === 0 && Simplify[(R /. x -> 2) - (Log[2]/2 + ep Log[2]^2/2)] === 0]];
  Check1["prefactor Log[-x] with a power of x", With[{R = MBEvaluate[Log[-x] x^z BarnesKernel, {ep, 0}, Method -> "SymbolicSum",
      BarnesReduce -> False, Complex -> True], Ref = Log[-x] (1 - x + x Log[x])/(1 - x)^2},
    AllTrue[{-1/2, 1/3, 3}, Abs[N[(R - Ref) /. x -> #, 30]] < 10^-25 &]]];
  Check1["prefactor Sqrt[-x]", MBEvaluate[Sqrt[-x] x^ep BarnesKernel, {ep, 0}, Method -> "SymbolicSum", Complex -> True] ===
    Sqrt[-x]/2];
  (* the real part is that of the product: the methods took the real part of the rest, I/2, and the result was 0 *)
  Check1["complex prefactor on a given domain", With[{R = MBEvaluate[I Log[1 - x] BarnesKernel, {ep, 0}, Method -> "SymbolicSum",
      ParameterAssumptions -> {x > 0}]},
    AllTrue[{1/2, 2, 5}, Abs[N[(R + Arg[1 - x]/2) /. x -> #, 30]] < 10^-25 &] && Abs[N[R /. x -> 2] + Pi/2] < 10^-12]];
  Check1["a logarithm inside a sum keeps a condition", With[{R = MBEvaluate[(Log[-x] + ep) x^z BarnesKernel, {ep, 0},
      Method -> "SymbolicSum", BarnesReduce -> False, Complex -> True]},
    Head[R] === ConditionalExpression && (R /. x -> -1/2) === Undefined &&
      Abs[N[(R - Log[-x] (1 - x + x Log[x])/(1 - x)^2) /. x -> 1/2, 30]] < 10^-25]];
  (* R5.4 a skipped verification is no contour value: cached as $Failed while MBCHVerifyDiff = False, it was returned after
     MBCHVerifyDiff = True in the same kernel (review of 5045340).  The contour value of Gamma[-s] Gamma[1 + s] x^s at
     x = 1/2 is 2/3 *)
  Check1["verification enabled after a skip in one kernel", Block[{$ContextPath = MBAnalytica`Private`SymbolicSumContextPath,
      MBAnalytica`SymbolicSum`Private`MBCHScale = {Global`x}, MBAnalytica`SymbolicSum`Private`MBCHDomain = 0 < Global`x < 1,
      MBAnalytica`SymbolicSum`Private`MBCHProbePoint = {1/2}, MBAnalytica`SymbolicSum`Private`MBVerifyCache = <||>,
      MBAnalytica`SymbolicSum`Private`MBCHVerifyDiff = False, MBAnalytica`SymbolicSum`Private`MBCHPhaseUsed = False,
      MBAnalytica`SymbolicSum`Private`MBCHPhaseContour = False, MBAnalytica`SymbolicSum`Private`MBCHNegativeBases = {},
      MBAnalytica`SymbolicSum`Private`MBCHNumTime = 30},
    Module[{Off1, On1},
      Off1 = MBAnalytica`SymbolicSum`Private`MBVerify[{Global`s -> -1/2}, {Global`x}, {-Global`s, 1 + Global`s}, {}];
      MBAnalytica`SymbolicSum`Private`MBCHVerifyDiff = True;
      On1 = MBAnalytica`SymbolicSum`Private`MBVerify[{Global`s -> -1/2}, {Global`x}, {-Global`s, 1 + Global`s}, {}];
      Off1 === $Failed && NumericQ[On1] && Abs[On1 - 2/3] < 10^-15]]]];
(* R6.4 the prefactor is classified by its structure: Together built the common denominator of 100 logarithms over x + k
   first and took more than 15 s (review of c51fb0a).  A sum or product of rational terms and an integer power of one
   stay rational, anything else is taken out as written *)
Check1["prefactor of 100 logarithms classified at once", With[{P100 = Sum[Log[1 + K1 x]/(x + K1), {K1, 1, 100}]},
  With[{T = AbsoluteTiming[MBAnalytica`Private`RationalFunctionQ[P100, {x}]]}, T[[1]] < 1 && T[[2]] === False]]];
Check1["rational sums stay rational", MBAnalytica`Private`RationalFunctionQ[(1 + x)/(x^2 + 3) + x^2/(x - 2) + Log[2] x, {x}] &&
  MBAnalytica`Private`RationalFunctionQ[((1 + x) (2 - x))^-3, {x}] && ! MBAnalytica`Private`RationalFunctionQ[Sqrt[x^2], {x}] &&
  ! MBAnalytica`Private`RationalFunctionQ[x + Log[x], {x}] && MBAnalytica`Private`RationalFunctionQ[Pi^2/6, {x}]];
If[MethodQ["SymbolicSum"],
  Check1["prefactor of 100 logarithms", With[{P100 = Sum[Log[1 + K1 x]/(x + K1), {K1, 1, 100}]},
    Expand[MBEvaluate[P100 BarnesKernel, {ep, 0}, Method -> "SymbolicSum", Complex -> True] - P100/2] === 0]]];
(* R6.6 the coefficients after the pushes in one pass, in a topological order of the oriented tree: the same sums as the
   NV rounds of propagation of c51fb0a (copied below), for every orientation and push map of a star and a branched tree,
   and the same first push of a chain of 14 vertices (review of c51fb0a) *)
OldCosmoPushed[Edges_List, Push_List, C0_List] := Module[{Cs, Prev, Earlier},
  Cs = C0;
  Prev = C0;
  Do[Cs = C0;
    Do[If[Push[[V]] =!= 0, Earlier = First[DeleteCases[Edges[[Push[[V]]]], V]]; Cs[[Earlier]] = Cs[[Earlier]] + Prev[[V]]],
      {V, Length[C0]}];
    Prev = Cs, {Length[C0]}];
  Cs];
Check1["cosmological pushes in one pass", AllTrue[{Table[{1, K1}, {K1, 2, 6}], {{1, 2}, {2, 3}, {2, 4}, {4, 5}, {4, 6}, {1, 7}}},
  Function[Edges, Module[{NV = Max[Flatten[Edges]], C0},
    C0 = Array[Symbol["Global`cc" <> ToString[#]] &, NV];
    AllTrue[Tuples[{1, 2}, Length[Edges]], Function[Orient, Module[{Later, Order1},
      Later = MapThread[#1[[#2]] &, {Edges, Orient}];
      Order1 = MBAnalytica`Private`CosmoPushOrder[Edges, Later, NV];
      AllTrue[Tuples[Table[Join[{0}, Select[Range[Length[Edges]], Later[[#]] === V &]], {V, NV}]], Function[P1,
        Expand[MBAnalytica`Private`CosmoPushed[Edges, P1, C0] - OldCosmoPushed[Edges, P1, C0]] === ConstantArray[0, NV] &&
          Expand[MBAnalytica`Private`CosmoPushed[Edges, P1, C0, Order1] - OldCosmoPushed[Edges, P1, C0]] === ConstantArray[0, NV]]]]]]]]]];
Check1["first push of a chain of 14 vertices", With[{N1 = 14}, MBAnalytica`Private`CosmoPushChoices[Table[{J1, J1 + 1}, {J1, N1 - 1}],
    Range[N1 - 1], Join[ConstantArray[1, N1 - 1], {N1^2}], Table[N1^2 - 2 (J1 - 1), {J1, N1 - 1}], {},
    Join[ConstantArray[1, N1 - 1], {N1^2}], Table[N1^2 - 2 (J1 - 1), {J1, N1 - 1}], {}, 1] === {Join[Range[12], {0, 0}]}]];
(* G2. an unbounded projection, V > c with c > 0 or V < c with c < 0, is inverted to the unit interval, V -> c/V, and
   every power of a base with V is split into the powers of its factors, each positive there.  SymbolicSum summed no
   series solution of the two-fold product on y > 1 before *)
Check1["the split of an inverted base", MBAnalytica`Private`SplitPower[1 + 2/Global`y, w, {Global`y}, 0 < Global`y < 1] ===
  (2 + Global`y)^w Global`y^-w];
Check1["a negative inverted base is not split", MBAnalytica`Private`SplitPower[1 - 2/Global`y, w, {Global`y},
  0 < Global`y < 1] === $Failed];
Check1["the inversion of y > 1", With[{D1 = MBAnalytica`Private`KinematicDomains[Gamma[-z] Gamma[1 + z] Global`y^z,
    {Global`y}, Global`y > 1]},
  D1["Forward"] === {Global`y -> 1/Global`y} && D1["Integrand"] === Gamma[-z] Gamma[1 + z] Global`y^-z]];
Do[If[MethodQ[M],
    Check1["an unbounded domain {0 < x < 1, y > 1} with " <> M, With[{R = MBEvaluate[Gamma[-z] Gamma[1 + z] x^z Gamma[-w]*
        Gamma[1 + w] Global`y^w, {ep, 0}, Method -> M, ParameterAssumptions -> {0 < x < 1, Global`y > 1}]},
      Simplify[R - 1/((1 + x) (1 + Global`y))] === 0]]],
  {M, {"SymbolicSum", "ExpandInt", "Subtraction"}}];
If[MethodQ["SymbolicSum"],
  Check1["an unbounded domain x > 1 with SymbolicSum", With[{R = MBEvaluate[Gamma[-z]^2 Gamma[1 + z]^2 x^z, {ep, 0},
      Method -> "SymbolicSum", ParameterAssumptions -> {x > 1}]},
    FullSimplify[R - Log[x]/(x - 1), x > 1] === 0]]];
(* R3.7 $KernelLaunch = 0 is one subkernel, with a message *)
Check1["$KernelLaunch = 0", Block[{Global`$KernelLaunch = 0},
  MBAnalytica`Private`KernelCountWarned = False;
  Check[MBAnalytica`Private`KernelCount[]; False, True, MBEvaluate::kernels] && MBAnalytica`Private`KernelCount[] === 1]];
(* R3.5 the benchmark checker takes the lowest order from the benchmark, not from the value: a value without its leading
   pole fails, the full value passes *)
Check1["benchmark checker refuses a truncated value", Module[{Dir = CreateDirectory[], Full, Lo1, Trunc, Run1, Kernel1},
  Block[{$ContextPath = $ContextPath}, Get[FileNameJoin[{TestRoot, "tests", "benchmark", "mb_symbolicsum_targets.m"}]]];
  Full = Expand[Normal[Series[Global`MB1Val, {Global`\[Epsilon], 0, 0}]]];
  Lo1 = Exponent[Full, Global`\[Epsilon], Min];
  Trunc = Expand[Full - Coefficient[Full, Global`\[Epsilon], Lo1] Global`\[Epsilon]^Lo1];
  (* the kernel of this installation through its launcher (the binary of $CommandLine needs the launcher's environment) *)
  Kernel1 = SelectFirst[{FileNameJoin[{$InstallationDirectory, "Executables", "WolframKernel"}],
    FileNameJoin[{$InstallationDirectory, "MacOS", "WolframKernel"}], First[$CommandLine]}, FileExistsQ];
  Run1[V_, Tag_] := Module[{F = FileNameJoin[{Dir, Tag <> ".m"}], Out},
    Put[<|"Value" -> V, "Seconds" -> 0|>, F];
    Out = RunProcess[{Kernel1, "-noprompt", "-script", FileNameJoin[{TestRoot, "tests", "benchmark", "mbevaluate_target.wls"}]},
      ProcessEnvironment -> Join[Association[GetEnvironment[]], <|"METHOD" -> "SymbolicSum", "KIND" -> "inc", "NAME" -> "MB1",
        "LO" -> "auto", "HI" -> "0", "OUT" -> Dir, "RECHECK" -> F, "KERNELS" -> "1"|>]];
    (* the kernel prints the strings of the result line in InputForm under -script: pass "True" *)
    StringContainsQ[Out["StandardOutput"], RegularExpression["MBEVAL_RESULT.*pass \"?True"]]];
  Lo1 < 0 && Run1[Full, "full"] && ! Run1[Trunc, "truncated"]]];

(* the review of f57501b *)
(* R7.11 the binomial integral Gamma[-z] Gamma[a + z] X^z with a positive half-integer a is Gamma(a) (1 + X)^(-a): the
   one-fold class refused the half-integer offset, and the general summation took more than 90 s for (1 + x)^(-1/2 - ep) *)
If[MethodQ["SymbolicSum"],
  Check1["binomial integral with a half-integer offset", With[{T = AbsoluteTiming[MBEvaluate[Gamma[-z] Gamma[1/2 + ep + z] x^z/
      Gamma[1/2 + ep], {ep, 1}, Method -> "SymbolicSum", Complex -> True, ParameterAssumptions -> 0 < x < 1]]},
    T[[1]] < 30 && Simplify[T[[2]] - Normal[Series[(1 + x)^(-1/2 - ep), {ep, 0, 1}]]] === 0]];
  Check1["binomial integral through ep^2", With[{R = MBEvaluate[Gamma[-z] Gamma[3/2 - 2 ep + z] x^z, {ep, 2},
      Method -> "SymbolicSum", Complex -> True, ParameterAssumptions -> 0 < x < 1]},
    Simplify[R - FunctionExpand[Normal[Series[Gamma[3/2 - 2 ep] (1 + x)^(-3/2 + 2 ep), {ep, 0, 2}]]]] === 0]];
  Check1["binomial class: one Gamma with a positive half-integer", With[{Q = MBAnalytica`OneFoldHyp`Private`BinomialQ},
    Q[Gamma[-z] Gamma[1/2 + ep + z]^2 x^z, ep] === $Failed && Q[Gamma[-z] Gamma[-1/2 + ep + z] x^z, ep] === $Failed &&
      Q[Gamma[-z] Gamma[1/3 + ep + z] x^z, ep] === $Failed && AssociationQ[Q[Gamma[-z] Gamma[1/2 + ep + z] x^z, ep]]]]];
(* R7.6 a parameter of a package's private context is a kinematic variable like any other: the output class took it for a
   leftover of a method, and every method refused Gamma[-z] Gamma[1 + z] p^z instead of 1/(1 + p) *)
Module[{P1 = Symbol["RegressionUser`Private`x"]},
  Scan[Function[M, If[MethodQ[M], Check1["a parameter of a private context with " <> M,
      Simplify[MBEvaluate[Gamma[-z] Gamma[1 + z] P1^z, {ep, 0}, Method -> M, Complex -> True] - 1/(1 + P1)] === 0]]],
    {"SymbolicSum", "ExpandInt", "Subtraction"}];
  If[MethodQ["SymbolicSum"], Check1["a parameter of a private context in the general summation",
    Simplify[MBEvaluate[Gamma[-z]^2 Gamma[1 + z]^2 P1^z, {ep, 0}, Method -> "SymbolicSum", Complex -> True] - Log[P1]/(P1 - 1)] === 0]]];

(* 3. and 6. need the integration engine *)
If[MethodQ["ExpandInt"] || MethodQ["Subtraction"],
  MBAnalytica`Private`WithoutUserValues[MBAnalytica`Private`LoadSymbolicInt[]];
  Clear[x, y, z, w, v];
  (* 2. replacing every user symbol by a private one changed the order of the kinematic variables against the internal
     symbols of the summation, and EvaluateMultiSums then summed none of the series of the Appell function
     F1(ep, ep, ep; 1 + ep; -u, -v), which SymbolicSum evaluates in about a minute.  Its coefficient of ep^2 is
     Li2(-u) + Li2(-v), from the double series term by term, compared numerically at u = 1/3, v = 1/5 (GiNaC) *)
  If[MethodQ["SymbolicSum"],
    F1a = Gamma[1 + ep]/Gamma[ep]^3 Gamma[-s] Gamma[-t] Gamma[ep + s + t] Gamma[ep + s] Gamma[ep + t]/Gamma[1 + ep + s + t] u^s v^t;
    Check1["Appell F1 with SymbolicSum through ep^2", With[{R = MBEvaluate[F1a, {u, v}, {ep, 2}, Method -> "SymbolicSum"]},
      With[{V = Expand[If[Head[R] === ConditionalExpression, First[R], R]]},
        Coefficient[V, ep, 0] === 1 && Coefficient[V, ep, 1] === 0 && FreeQ[Coefficient[V, ep, 2], ep] &&
          Abs[MBAnalytica`Private`NumericValue[Coefficient[V, ep, 2] /. {u -> 1/3, v -> 1/5}] -
            N[PolyLog[2, -1/3] + PolyLog[2, -1/5], 20]] < 10^-15]]]];
  Check1["corner search: minimal set of size three", MemberQ[Global`fcuVanishingSets[x y + x z + x w + y z w, {x, y, z, w}],
    s_ /; Sort[s] === Sort[{y -> 0, z -> 0, w -> 0}]]];
  Check1["corner letters: the face {y, z, w} -> 0 with x > 0",
    Global`fcuCornerLetters[x^2 (x y + x z + x w + y z w)^(-3 + ep), {x, y, z, w}, ep] =!= {}];
  Check1["corner letters: the origin of five variables",
    Global`fcuCornerLetters[(x + y + z + w + v)^(-5 + ep), {x, y, z, w, v}, ep] =!= {}];
  (* R6. corners of several letters, and of a letter that vanishes to a higher order (review of a6af3be) *)
  Check1["corner letters: three letters at the origin", Sort[Global`fcuCornerLetters[(x + y)^(-1 + ep) (x + z)^(-1 + ep) (y + z)^(-1 + ep),
    {x, y, z}, ep]] === Sort[{x + y, x + z, y + z}]];
  Check1["corner letters: a double zero", Global`fcuCornerLetters[(x^2 + y^2)^(-1 + ep), {x, y}, ep] === {x^2 + y^2}];
  Check1["corner letters: a weighted direction", Global`fcuCornerLetters[y (x + y^2)^(-2 + ep), {x, y}, ep] === {x + y^2}];
  Check1["corner letters: a union with a pole face", Global`fcuCornerLetters[z^(-1 + ep) (x + y + z)^(-1 + ep) (x + y)^(-1 + ep), {x, y, z}, ep] =!= {}];
  Check1["corner letters: convergent corners", Global`fcuCornerLetters[(x + y)^(-1 + ep) (y + z)^(-1 + ep), {x, y, z}, ep] === {} &&
    Global`fcuCornerLetters[y^2 (x + y^2)^(-2 + ep), {x, y}, ep] === {}];
  Check1["corner letters: an exponent that is no number", MissingQ[Global`fcuCornerLetters[(x + y)^(a + ep), {x, y}, ep]]];
  Check1["blow-up of three letters at the origin", With[{S = Catch[Global`fcuBlowUp[(x + y)^(-1 + ep) (x + z)^(-1 + ep) (y + z)^(-1 + ep),
      {x, y, z}, ep, False], Global`fcu$tag]},
    ListQ[S] && Length[S] >= 3 && AllTrue[S, Global`fcuCornerLetters[#[[1]], #[[2]], ep] === {} &]]];
  Check1["cube without jobs below its pole refused", FailureQ[MBAnalytica`Private`WithoutSymbolicSumRules[MBParameterSubtraction`PSPrepareCube[
    <|"Cube" -> (x + y)^(-1 + ep) (x + z)^(-1 + ep) (y + z)^(-1 + ep), "Variables" -> {x, y, z}, "Prefactor" -> 1|>, ep, -1, -1, {}]]]];
  If[MethodQ["Subtraction"],
    Check1["three-fold integral with that corner", With[{T = Gamma[-s] Gamma[1 - ep + s] Gamma[-t] Gamma[1 - ep + t] Gamma[-u] Gamma[1 - ep + u]/Gamma[1 - ep]^3*
        Gamma[-1 + 2 ep - s - t]/Gamma[2 ep - s - t] Gamma[ep + s - u]/Gamma[1 + ep + s - u] Gamma[1 + t + u]/Gamma[2 + t + u]},
      Simplify[MBEvaluate[T, {ep, -1}, Method -> "Subtraction", Complex -> True] - Pi^2/(12 ep)] === 0]]];
  (* the review of e4f55bd: a corner through a pole face along a weighted direction, x ~ y^2 *)
  Check1["corner letters: a weighted direction through a pole face", Global`fcuCornerLetters[x^(-1 + ep) y^3 (x + y^2)^(-2 + ep), {x, y}, ep] ===
    {x + y^2}];
  Check1["corner letters: a convergent weighted direction through a pole face",
    Global`fcuCornerLetters[x^(-1 + ep) y^5 (x + y^2)^(-2 + ep), {x, y}, ep] === {}];
  Check1["weighted face cube without jobs refused", FailureQ[MBAnalytica`Private`WithoutSymbolicSumRules[MBParameterSubtraction`PSPrepareCube[
    <|"Cube" -> x^(-1 + ep) y^3 (x + y^2)^(-2 + ep), "Variables" -> {x, y}, "Prefactor" -> 1|>, ep, -2, -2, {}]]]];
  (* R3.2 distinct logarithms do not cancel in the certificate, and the all-zero words of the endpoint jets are kept *)
  Check1["log certificate", With[{C1 = MBJobConvergence`mbeJobConvergenceCertificate[#, {x}]["Certified"] &},
    C1[(Log[x] - Log[1 - x])/x] === False && C1[Log[x]/x] === False && C1[Log[x]] === True &&
      C1[Log[x]/(x (1 + x)) - Log[x]/x] === True && C1[1/Log[x]] === False]];
  Check1["last folds: divergent refused, convergent exact", Module[{Gnum, Fold1},
    Gnum[E1_] := N[E1 /. {HoldPattern[PolyLogTools`G[0, A_]] :> Log[A], HoldPattern[PolyLogTools`G[1, A_]] :> Log[1 - A],
      HoldPattern[PolyLogTools`G[-1, A_]] :> Log[1 + A], HoldPattern[PolyLogTools`G[0, 0, A_]] :> Log[A]^2/2,
      HoldPattern[PolyLogTools`G[0, 1, A_]] :> -PolyLog[2, A], HoldPattern[PolyLogTools`G[0, -1, A_]] :> -PolyLog[2, -A],
      HoldPattern[PolyLogTools`G[-1, 0, A_]] :> Log[A] Log[1 + A] + PolyLog[2, -A]}, 40];
    Fold1[F_] := MBAnalytica`Private`WithoutSymbolicSumRules[Block[{MBExactLastFold`Private`gatePts = {1/3, 2/3}},
      KeyTake[MBExactLastFold`mbeLastFoldIntegrate[F, {}, x, Gnum], {"Status", "Value"}]]];
    Fold1[(PolyLogTools`G[0, x] - PolyLogTools`G[1, x])/x]["Status"] === "ZERO_NONCANCEL" &&
      Fold1[PolyLogTools`G[0, x]/x]["Status"] === "ZERO_NONCANCEL" &&
      Fold1[PolyLogTools`G[0, x]] === <|"Status" -> "ok", "Value" -> -1|> &&
      Fold1[-PolyLogTools`G[1, x]/x] === <|"Status" -> "ok", "Value" -> Pi^2/6|> &&
      Fold1[PolyLogTools`G[0, x]/(x (1 + x)) - PolyLogTools`G[0, x]/x] === <|"Status" -> "ok", "Value" -> Pi^2/12|>]];
  (* R4.5B an exact endpoint coefficient is zero only exactly: the coefficient 1/10^13 passed the bound 10^-12 and the
     divergent integral of (G[0,x] - G[1,x])/(10^13 x) got the value Pi^2/(6 10^13) (review of 07d9877) *)
  Check1["last folds: a small exact divergence refused", Module[{Gnum, Fold1},
    Gnum[E1_] := N[E1 /. {HoldPattern[PolyLogTools`G[0, A_]] :> Log[A], HoldPattern[PolyLogTools`G[1, A_]] :> Log[1 - A],
      HoldPattern[PolyLogTools`G[0, 0, A_]] :> Log[A]^2/2, HoldPattern[PolyLogTools`G[0, 1, A_]] :> -PolyLog[2, A]}, 40];
    Fold1[F_] := MBAnalytica`Private`WithoutSymbolicSumRules[Block[{MBExactLastFold`Private`gatePts = {1/3, 2/3}},
      KeyTake[MBExactLastFold`mbeLastFoldIntegrate[F, {}, x, Gnum], {"Status", "Value"}]]];
    Fold1[(PolyLogTools`G[0, x] - PolyLogTools`G[1, x])/(10^13 x)]["Status"] === "ZERO_NONCANCEL" &&
      Fold1[-PolyLogTools`G[1, x]/(10^13 x)] === <|"Status" -> "ok", "Value" -> Pi^2/(6 10^13)|>]];
  (* R4.5A a corner through pole faces where a face variable stays away from its end: the maximal faced corner alone
     missed it, and the cube gave 0 instead of 1/(5 eps^3) (review of 07d9877) *)
  Check1["corner letters: a face variable away from its end", Sort[Global`fcuCornerLetters[x^(-1 + ep) z^(-1 + ep) y^4*
      (x + y^2)^(-2 + ep) (x z + y)^(-1 + ep), {x, y, z}, ep]] === Sort[{x + y^2, y + x z}]];
  Check1["cube with that corner refused", FailureQ[MBAnalytica`Private`WithoutSymbolicSumRules[MBParameterSubtraction`PSPrepareCube[
    <|"Cube" -> x^(-1 + ep) z^(-1 + ep) y^4 (x + y^2)^(-2 + ep) (x z + y)^(-1 + ep), "Variables" -> {x, y, z}, "Prefactor" -> 1|>,
    ep, -3, -3, {}]]]];
  (* R4.4A the source gate on a domain that no grid point reaches *)
  Check1["source-gate points of a thin domain", With[{P = MBParameter`Private`parameterPoints[{Global`u, Global`v},
      0 < Global`u < 1 && 0 < Global`v < 1 && 0 < Global`u - Global`v < 1/100]},
    Length[P] === 2 && AllTrue[P, TrueQ[(0 < Global`u < 1 && 0 < Global`v < 1 && 0 < Global`u - Global`v < 1/100) /. #] &]]];
  If[MethodQ["ExpandInt"],
    Check1["ExpandInt on a thin domain", With[{R = MBEvaluate[Gamma[-s] Gamma[1 + s] Gamma[-t] Gamma[1 + t]*
        Gamma[1 + s + t]/Gamma[2 + s + t] Global`u^s Global`v^t, {ep, 0}, Method -> "ExpandInt",
        ParameterAssumptions -> {0 < Global`u < 1, 0 < Global`v < 1, 0 < Global`u - Global`v < 1/100}]},
      R =!= $Failed && Abs[MBAnalytica`Private`NumericValue[R /. {Global`u -> 1/2, Global`v -> 99/200}] -
        N[(Log[3/2] - Log[299/200])/(1/200), 30]] < 10^-15]]];
  (* R5.2 a square factor comes out of a root only with a fixed sign on 0 < x < 1, 0 < u < 1: (1 - 2 x)^2 was read at
     x = 1/2 and came out as 0, and the finite integral of (2 y + 4)/((y + 2)^2 - u (1 - 2 x)^2) over the unit square got
     2 Log[3/2] instead of Log[(9 - u)/(4 - u)] + 6/Sqrt[u] ArcTanh[Sqrt[u]/3] - 4/Sqrt[u] ArcTanh[Sqrt[u]/2] (review of
     5045340).  It is now refused or exact *)
  Check1["last folds: square factors with a zero stay in the root", Block[{MBExactLastFold`Private`xv = x},
    With[{A = MBExactLastFold`Private`squareSplit[Global`psParameter1 (1 - 2 x)^2],
        B = MBExactLastFold`Private`squareSplit[Global`psParameter1 (1 - x)^2 x^2 (3 - x)^2]},
      A[[1]] === 1 && Expand[A[[2]] - Global`psParameter1 (1 - 2 x)^2] === 0 &&
        Expand[B[[1]] - (1 - x) x (3 - x)] === 0 && B[[2]] === Global`psParameter1]]];
  Check1["last folds: a finite integral through a square root", Module[{Dir = CreateDirectory[], R, U0, Ref},
    Export[FileNameJoin[{Dir, "requests.json"}], <|"jobs" -> {<|"id" -> "square_split", "request" -> <|"op" -> "hyperflint",
        "expr" -> "(2*y+4)/((y+2)^2-psParameter1*(1-2*x)^2)", "vars_int" -> {"y", "x"}, "vars" -> {"y", "x", "psParameter1"},
        "vars_int_from" -> {"0", "0"}, "vars_int_to" -> {"1", "1"}, "native_unit_interval" -> True, "check_divergences" -> True,
        "algebraic_letters" -> True, "spectator_algebraic_letters" -> True, "canonical_emission" -> True,
        "mzv_data_path" -> FileNameJoin[{TestRoot, "dep", "IntVolFLINT", "data", "mzv_reductions.json"}]|>,
        "orders" -> {{"y", "x"}}|>}|>, "RawJSON"];
    R = MBAnalytica`Private`WithoutSymbolicSumRules[Block[{$ContextPath = Prepend[$ContextPath, "PolyLogTools`"]},
      MBExactLastFold`mbeExactLastFold[Dir, "square_split", "Write" -> False, "EngineSeconds" -> 120, "RequireCertificate" -> True,
        "CrossCheck" -> False, "Log" -> (Null &)]]];
    AssociationQ[R] && StringQ[R["Status"]] && (R["Status"] =!= "LASTFOLD_DONE" ||
      (U0 = R["ValueAt"]["u"];
       Ref = Log[(9 - U0)/(4 - U0)] + 6/Sqrt[U0] ArcTanh[Sqrt[U0]/3] - 4/Sqrt[U0] ArcTanh[Sqrt[U0]/2];
       Abs[ToExpression[R["ValueAt"]["numeric"]] - N[Ref, 40]] < 10^-20))]];
  (* R5.1 the engine methods solve the integral without its prefactor: with Log[-x] in it they refused every order *)
  Do[If[MethodQ[M],
      Check1["prefactor Log[-x] with " <> M, With[{R = MBEvaluate[Log[-x] x^ep BarnesKernel, {ep, 1}, Method -> M]},
        (R /. x -> -1) === 0 && Simplify[(R /. x -> 2) - (Log[2]/2 + ep Log[2]^2/2)] === 0]]],
    {M, {"ExpandInt", "Subtraction"}}];
  (* R6.1 points with distinct coordinates for any number of parameters: with nine, only diagonal points were left, u = v,
     where the candidates of (Log[1 + u] - Log[1 + v])/(u - v) have a removable singularity, and ExpandInt refused the
     integral (review of c51fb0a).  Up to eight parameters the points are those of before *)
  Check1["source-gate points with distinct coordinates for 9 to 12 parameters", AllTrue[Range[9, 12], Function[N1,
    With[{Ps = Array[Symbol["Global`pp" <> ToString[#]] &, N1]}, With[{Dom = And @@ Map[0 < # < 1 &, Ps]},
      With[{P = MBParameter`Private`parameterPoints[Ps, Dom]},
        Length[P] === 2 && AllTrue[P, DuplicateFreeQ[Values[#]] && TrueQ[Dom /. #] &]]]]]]];
  Check1["source-gate points of eight parameters as before", With[{Ps = Array[Symbol["Global`pp" <> ToString[#]] &, 8]},
    Map[Values, MBParameter`Private`parameterPoints[Ps, And @@ Map[0 < # < 1 &, Ps]]] ===
      {{1/3, 2/5, 3/7, 4/9, 5/11, 6/13, 7/15, 8/17}, {1/2, 2/7, 3/8, 2/9, 5/12, 3/10, 4/11, 5/13}}]];
  If[MethodQ["ExpandInt"],
    Check1["ExpandInt with nine parameters", Module[{Ps, W1, R},
      Ps = Join[{Global`u, Global`v}, Array[Symbol["Global`ww" <> ToString[#]] &, 7]];
      W1 = Times @@ Drop[Ps, 2];
      R = MBEvaluate[W1 Gamma[-s] Gamma[1 + s] Gamma[-t] Gamma[1 + t] Gamma[1 + s + t]/Gamma[2 + s + t] Global`u^s Global`v^t,
        {ep, 0}, Method -> "ExpandInt", Complex -> True, ParameterAssumptions -> And @@ Map[0 < # < 1 &, Ps]];
      R =!= $Failed && Abs[MBAnalytica`Private`NumericValue[(R - W1 (Log[1 + Global`u] - Log[1 + Global`v])/(Global`u - Global`v)) /.
        Thread[Ps -> Range[9]/23]]] < 10^-20]]];
  (* R6.2 the Newton expansion of a Barnes polynomial through its degree: (v+1)...(v+41) gave 41 zeros, and the reduction
     of P Gamma[1 + v]^2 Gamma[1 - v]^2/(41! 10^13), whose value is 42/(43 44 10^13) by Barnes' first lemma, returned no
     term (review of c51fb0a) *)
  Check1["Newton expansions of degree 40 and 41", AllTrue[{40, 41}, Function[D1, With[{P = Product[Global`vv + 1 + J1, {J1, 0, D1 - 1}]},
      With[{C1 = Global`mbeBPRNewton[P, Global`vv, 1]}, ListQ[C1] && Length[C1] === D1 + 1 &&
        Expand[P - Sum[C1[[K1 + 1]] Product[Global`vv + 1 + J1, {J1, 0, K1 - 1}], {K1, 0, Length[C1] - 1}]] === 0]]]] &&
    Global`mbeBPRNewton[Global`vv + Log[Global`vv], Global`vv, 1] === $Failed];
  Check1["Barnes reduction of a degree-41 polynomial", With[{R = Global`mbeBPRReduceVar[Product[Global`vv + 1 + J1, {J1, 0, 40}]*
      Gamma[1 + Global`vv]^2 Gamma[1 - Global`vv]^2/(41! 10^13), Global`vv, {Global`vv}, {Global`vv -> -1/2}]},
    ListQ[R] && Together[Total[R] - 42/(43 44 10^13)] === 0]];
  (* R6.3 a root is merged with a registered one only through the ratio of the principal roots: with -u registered first,
     Sqrt[u] became I Sqrt[-u] = -Sqrt[u] (review of c51fb0a) *)
  Check1["last folds: principal roots in either order", Module[{U = Global`psParameter1, A, B, Back},
    Back[E1_] := (E1 /. MBExactLastFold`Private`backRules[]) /. U -> 1/3;
    MBExactLastFold`mbeLastFoldFibrate[0, x, U/2];
    A = MBExactLastFold`Private`sqSym[-U];
    B = MBExactLastFold`Private`sqSym[U];
    With[{Neg = {Back[A], Back[B]}},
      MBExactLastFold`mbeLastFoldFibrate[0, x, U/2];
      B = MBExactLastFold`Private`sqSym[U];
      A = MBExactLastFold`Private`sqSym[-U];
      Simplify[Neg - {I/Sqrt[3], 1/Sqrt[3]}] === {0, 0} && Simplify[{Back[A], Back[B]} - {I/Sqrt[3], 1/Sqrt[3]}] === {0, 0}]]];
  Check1["last folds: a fibration through both roots", With[{R = MBAnalytica`Private`WithoutSymbolicSumRules[MBExactLastFold`mbeLastFoldFibrate[
      Sqrt[-Global`psParameter1] + 2 Sqrt[Global`psParameter1], x, Global`psParameter1/2]]},
    Simplify[((R["Sfib"] /. R["RootBack"]) /. Global`psParameter1 -> 1/3) - (2 + I)/Sqrt[3]] === 0]];
  (* R6.5 the keys of the pieces carry the code of the engine: a value computed before a fix of the solvers was served
     after it, with the same key for 5045340 and c51fb0a (review of c51fb0a) *)
  Check1["piece keys change with the code of the engine", Module[{Dir = CreateDirectory[], Src, A, B},
    Src = MBAnalytica`SymbolicInt`Private`$mbtSourceDirectory;
    Scan[CopyFile[#, FileNameJoin[{Dir, FileNameTake[#]}]] &, FileNames["mbe*Barnes*.m", Src]];
    A = MBAnalytica`SymbolicInt`Private`mbtCodeStateOf[Dir];
    With[{St = OpenAppend[FileNameJoin[{Dir, "mbeBarnesPreReduce.m"}]]}, WriteString[St, "\n(* a fix *)\n"]; Close[St]];
    B = MBAnalytica`SymbolicInt`Private`mbtCodeStateOf[Dir];
    MBAnalytica`SymbolicInt`Private`$mbtCacheVersion === 9 && A =!= B &&
      MBAnalytica`SymbolicInt`Private`mbtFingerprintOf[A] =!= MBAnalytica`SymbolicInt`Private`mbtFingerprintOf[B] &&
      MBAnalytica`SymbolicInt`Private`mbtNativeFingerprint[] ===
        MBAnalytica`SymbolicInt`Private`mbtFingerprintOf[MBAnalytica`SymbolicInt`Private`mbtCodeState[]]]];
  (* R5.3 a divergent endpoint coefficient is zero only exactly, or for a certified job by the numbers: the constant
     G[0, 1 + 1/10^13] = Log[1 + 1/10^13] passed as zero through a scale with its G set to 1, and the divergent integral of
     G[0, 1 + 1/10^13] (G[0, x] - G[1, x])/x got Pi^2 G[0, 1 + 1/10^13]/6 (review of 5045340) *)
  Check1["last folds: a small constant is no zero", Module[{Gnum, Fold1, C1 = PolyLogTools`G[0, 1 + 1/10^13]},
    Gnum[E1_] := N[E1 /. {HoldPattern[PolyLogTools`G[0, A_]] :> Log[A], HoldPattern[PolyLogTools`G[1, A_]] :> Log[1 - A],
      HoldPattern[PolyLogTools`G[0, 0, A_]] :> Log[A]^2/2, HoldPattern[PolyLogTools`G[0, 1, A_]] :> -PolyLog[2, A]}, 40];
    Fold1[F_] := MBAnalytica`Private`WithoutSymbolicSumRules[Block[{MBExactLastFold`Private`gatePts = {1/3, 2/3}},
      KeyTake[MBExactLastFold`mbeLastFoldIntegrate[F, {}, x, Gnum], {"Status", "Value"}]]];
    MBAnalytica`Private`WithoutSymbolicSumRules[MBExactLastFold`Private`endpointZeroQ[C1, Gnum]] === False &&
      Fold1[C1 (PolyLogTools`G[0, x] - PolyLogTools`G[1, x])/x]["Status"] === "ZERO_NONCANCEL" &&
      Fold1[-C1 PolyLogTools`G[1, x]/x] === <|"Status" -> "ok", "Value" -> Pi^2 C1/6|>]];
  Check1["last folds: identities of G functions of the parameter", Module[{U = Global`psParameter1, G1, G2, Z, Id},
    G1 = MBExactLastFold`Private`makeGnum[1/3];
    G2 = MBExactLastFold`Private`makeGnum[2/7];
    Z[E1_, Cert_] := MBAnalytica`Private`WithoutSymbolicSumRules[Block[{$ContextPath = Prepend[$ContextPath, "PolyLogTools`"],
        MBExactLastFold`Private`endpointCertified = Cert, MBExactLastFold`Private`endpointExtraGnums = {G2}},
      MBExactLastFold`Private`endpointZeroQ[E1, G1]]];
    (* Log[1 - u/2] + Log[2/(2 - u)] = 0 *)
    Id = PolyLogTools`G[1, U/2] + PolyLogTools`G[2 (-1 + U/2)/U, 1];
    Z[Id, True] === True && Z[Id, False] === False &&
      Z[PolyLogTools`G[1, U/2] - PolyLogTools`G[2 (-1 + U/2)/U, 1], True] === False &&
      Z[PolyLogTools`G[1, U/2] - PolyLogTools`G[1, U/2 + 1/10^20], True] === False &&
      Z[PolyLogTools`G[1, U/2]/10^40, True] === False && Z[PolyLogTools`G[0, 1, 1] + Pi^2/6, False] === True]];
  (* R5.5 a claim is its holder's PID and start time: one with the PID of this kernel and another start time, of an
     earlier process, was waited for until the wait limit, four hours by default, and so was a live claim of this kernel
     itself, which no other process can finish (review of 5045340) *)
  If[TrueQ[Global`$orsInstalled],
    Check1["residue store: stale and own claims with the PID of this kernel", Module[{Dir = CreateDirectory[], Case1, A, B, C},
      Case1[Key_, Pid_, Started_] := Module[{Claim = FileNameJoin[{Dir, Key <> ".claim"}], Calls = 0, T, R},
        CreateDirectory[Claim];
        Export[FileNameJoin[{Claim, "owner"}], ToString[Pid] <> "|" <> Started, "Text"];
        {T, R} = AbsoluteTiming[Global`orsStoredCall[Key, (Calls++; {7}), MatchQ[#, {7}] &, False]];
        {R, Calls, T, DirectoryQ[Claim], FileExistsQ[FileNameJoin[{Dir, Key <> ".wxf"}]]}];
      Block[{Global`$oftResidueStore = Dir, Global`$oftClaimWaitLimit = 30, Global`$oftClaimPoll = 1/10,
          Global`$orsHelperMode = False},
        A = Case1["stale", $ProcessID, "Thu Jan  1 00:00:00 1970"];
        B = Case1["dead", 999999999, "Thu Jan  1 00:00:00 1970"];
        C = Case1["own", $ProcessID, Global`orsStartTime[$ProcessID]]];
      (* released and stored at once; released and stored; closed at once and left to its holder *)
      A[[1 ;; 2]] === {{7}, 1} && A[[3]] < 10 && ! A[[4]] && A[[5]] && B[[1 ;; 2]] === {{7}, 1} && ! B[[4]] && B[[5]] &&
        C[[1 ;; 2]] === {{7}, 1} && C[[3]] < 10 && C[[4]] && ! C[[5]]]]];
  (* R3.6 the residue store repairs a corrupt value and an ownerless claim; every start of helpers has its own job
     directory, and an abort during the start stops the helpers already started *)
  If[TrueQ[Global`$orsInstalled],
    Check1["residue store: corrupt value, ownerless claim", Module[{Dir = CreateDirectory[], Calls = 0, A, B},
      Block[{Global`$oftResidueStore = Dir, Global`$oftClaimGrace = 1},
        Export[FileNameJoin[{Dir, "k1.wxf"}], "not a value", "Text"];
        A = Global`orsStoredCall["k1", (Calls++; {1, 2}), (ListQ[#] && Length[#] === 2 &), False];
        B = Global`orsStoredCall["k1", (Calls++; {3, 4}), (ListQ[#] && Length[#] === 2 &), False];
        CreateDirectory[FileNameJoin[{Dir, "k2.claim"}]];
        Pause[2];
        A === {1, 2} && B === {1, 2} && Calls === 1 &&
          TimeConstrained[Global`orsStoredCall["k2", {5, 6}, (ListQ[#] && Length[#] === 2 &), False], 60, $TimedOut] === {5, 6}]]];
    Check1["helpers: own job directory, stopped on an abort", Module[{Dir = CreateDirectory[], Fake, A, B, Left1},
      Fake = FileNameJoin[{Dir, "fakekernel.sh"}];
      Export[Fake, "#!/bin/sh\nsleep 4317\n", "Text"];
      RunProcess[{"chmod", "+x", Fake}];
      Block[{Global`$oftResidueStore = Dir, MBAnalytica`SymbolicInt`Private`$mbtMathExecutable = Fake},
        A = Global`orsStartHelpers[<|"Kind" -> "Family"|>, "tag", 0, False];
        B = Global`orsStartHelpers[<|"Kind" -> "Family"|>, "tag", 0, False];
        TimeConstrained[Global`orsStartHelpers[<|"Kind" -> "Family"|>, "tag2", 2, False], 3]];
      Pause[2];
      (* the bracket keeps pgrep from matching the command line of this shell *)
      Left1 = StringTrim[RunProcess[{"/bin/sh", "-c", "pgrep -f 'sleep 431[7]' | wc -l"}, "StandardOutput"]];
      A[[2]] =!= B[[2]] && Left1 === "0"]]];
  Check1["Euclidean partial fractions keep the quotient", With[{F1 = x^2/((x + 1) (x + 2))}, Together[IV$EuclideanApart[F1, x] - F1] === 0]];
  (* E1. the ExpandInt closure of the cosmological blocks: the constant half-integer part of a kinematic power is taken
     out of the kernel, u^(-1/2 - z) = u^(-1/2) u^(-z), and the source gate samples points with distinct parameters
     first, since equal parameters lie on the letters u_i - u_j of many candidates *)
  Check1["kinematic power with a constant half-integer offset split", With[{S = MBParameter`Private`splitKinematicConstants[
      Global`u^(-1/2 - z) Gamma[-z] Gamma[1 + z], {z}, 0 < Global`u < 1]},
    S[[1]] === Global`u^(-1/2) && Simplify[S[[2]] - Global`u^(-z) Gamma[-z] Gamma[1 + z]] === 0]];
  Check1["source-gate points with distinct parameters first", With[{P = MBParameter`Private`parameterPoints[{Global`u1, Global`u2},
      0 < Global`u1 < 1 && 0 < Global`u2 < 1]},
    Length[P] === 2 && AllTrue[P, DuplicateFreeQ[Values[#]] &]]];
  (* perf A of the review: the orders of a large block are formed without its permutations *)
  Check1["integration orders of eleven variables", With[{Vs = Array[Symbol["Global`axis" <> ToString[#]] &, 11]},
    With[{T = AbsoluteTiming[MBParameterSubtractionHF`Private`heurOrders[Times @@ (1/(1 + #) & /@ Vs), Vs, 48]]},
      T[[1]] < 30 && AssociationQ[T[[2]]] && Length[T[[2]]["Orders"]] === 48 && DuplicateFreeQ[T[[2]]["Orders"]]]]];
  Check1["integration orders as before", With[{B = {{a1, a2}, {b1, b2, b3}, {c1}}},
    MBParameterSubtractionHF`Private`boundedOrders[B, 20] === Take[Flatten[Outer[Join, Permutations[B[[1]]], Permutations[B[[2]]],
      Permutations[B[[3]]], 1], 2], UpTo[20]]]];
  Check1["native integrator: two-dimensional cube", With[{R = Block[{Global`$ivfChartThreads = 1, Global`$ivfChartPerChart = 1},
      Global`ivfExactCube[1/(1 + x + y^2), {x, y}, 30, "OrderHint" -> {x, y}]]},
    R === $Failed || Abs[N[R, 30] - N[Log[3/2] + 2 Sqrt[2] ArcTan[1/Sqrt[2]] - Pi/2, 30]] < 10^-20]];
  (* the reference is the y, z integral of Log[(2 + y^2 + z^2)/(1 + y^2 + z^2)] by NIntegrate with WorkingPrecision 40 and
     PrecisionGoal 25 in a fresh kernel; the three-dimensional NIntegrate with WorkingPrecision 25 is wrong in the eighth
     digit (0.48960288...) *)
  Check1["native integrator: no wrong three-dimensional cube", With[{R = Block[{Global`$ivfChartThreads = 1, Global`$ivfChartPerChart = 1},
      Global`ivfExactCube[1/(1 + x + y^2 + z^2), {x, y, z}, 30, "OrderHint" -> {x, y, z}]]},
    R === $Failed || Abs[N[R, 20] - 48960293731869148046/10^20] < 10^-15]];
  (* the review of f57501b *)
  (* R7.1A the side of a pole of the one-fold closer is read at eps = 0: the fixed probe eps = -1/100 lay beyond the
     crossing at eps = -199/28000 on the contour Re z = -221/280, and the residue Gamma[3/2] was subtracted *)
  If[MethodQ["Subtraction"],
    Check1["one-fold closer: the poles at eps = 0", Simplify[MBEvaluate[Gamma[-z] Gamma[3/2 + 100 ep + z], {ep, 0},
        Method -> "Subtraction", BarnesReduce -> False, Complex -> True] - Sqrt[Pi/2]/4] === 0 &&
      Simplify[MBEvaluate[Gamma[-z] Gamma[2 + 100 ep + z], {ep, 0}, Method -> "Subtraction", BarnesReduce -> False,
        Complex -> True] - 1/4] === 0]];
  (* R7.1B the probe of a faithful cube on the safe side of every crossing: a real part that starts on an integer was
     skipped, and Gamma[2 + 100 eps + z] on Re z = -1 got the probe -1/40 beyond its crossing at -1/100 (5/4, not 1/4) *)
  Check1["faithful cubes: a safe probe at an integer start", AllTrue[{{Gamma[-z] Gamma[2 + 100 ep + z], {z -> -1}, 1/4},
      {Gamma[-z] Gamma[3/2 + 100 ep + z], {z -> -1/2}, Sqrt[Pi/2]/4}}, Function[C1, Module[{En, R, V},
      En = Global`fcuSafeEps[C1[[1]], {z}, C1[[2]], ep];
      R = Global`fcuInvertV2[C1[[1]], {z}, C1[[2]], ep, {z}, ep -> En, {}];
      V = If[AssociationQ[R] && ! TrueQ[R["Failed"]], If[R["Vars"] === {}, (R["Prefactor"] R["Cube"]) /. ep -> 0,
        Integrate[(R["Prefactor"] R["Cube"]) /. ep -> 0, Sequence @@ ({#, 0, 1} & /@ R["Vars"])]], $Failed];
      -1/100 < En < 0 && V =!= $Failed && Simplify[V - C1[[3]]] === 0]]]];
  (* R7.3 an Abs goes only where its sign is proved on the cube: eight random points in (0.05, 0.95) took x - 1/100 for
     positive, and Euler2MPL returned 49/100 with AllSucceeded instead of 4901/10000 *)
  Check1["Abs kept unless its sign is proved", Module[{X1 = Global`absTestX, Y1 = Global`absTestY, R},
    R = MBAnalytica`SymbolicInt`Euler2MPL[<|"EulerIntegrands" -> {{Abs[X1 - 1/100], {X1}}}|>, "Verbose" -> False];
    AssociationQ[R] && (! TrueQ[R["AllSucceeded"]] || R["MPLResult"] === 4901/10000) &&
      MBAnalytica`SymbolicInt`Private`mbeCleanAbs[Abs[X1 - 1/100], {X1}] === Abs[X1 - 1/100] &&
      MBAnalytica`SymbolicInt`Private`mbeCleanAbs[Abs[X1 - 2], {X1}] === 2 - X1 &&
      MBAnalytica`SymbolicInt`Private`mbeCleanAbs[Abs[(X1 - 1/2)^2 Y1], {X1, Y1}] === (X1 - 1/2)^2 Y1]];
  (* R7.4 the native integrator gets exact integer exponents only: x^(2 Pi) passed the eligibility filter, the native
     parser read the 2 of 2*hfPI, and IntVolIntegrate served the certified value 1/3 instead of 1/(1 + 2 Pi) *)
  Check1["no native integration of an irrational exponent", Module[{X1 = Global`ivfTestX, R},
    R = Block[{Global`$ivfSeconds = 5}, Global`IntVolIntegrate[X1^(2 Pi), {X1}]];
    ! Global`ivfEligibleCubeQ[X1^(2 Pi), {X1}] && Global`ivfEligibleCubeQ[Sqrt[X1]/(1 + X1), {X1}] &&
      Global`ivfExactCube[X1^(2 Pi), {X1}, 5] === $Failed && AssociationQ[R] &&
      (R["Result"] === $Failed || Simplify[R["Result"] - 1/(1 + 2 Pi)] === 0)]];
  (* R7.4 and R7.9 the native requests: an exponent is read whole, and the bounds [-Infinity, b] have the Jacobian +1 *)
  Check1["native exponents and negative infinite bounds", Module[{Run1, Int1},
    Run1[Req_] := Quiet[ImportString[RunProcess[{Global`$MBStandardHyperFLINTGuardedBinary, "eval-json"}, "StandardOutput",
      ExportString[Req, "RawJSON", "Compact" -> True], ProcessEnvironment -> <|"OMP_NUM_THREADS" -> "1"|>], "RawJSON"]];
    Int1[Expr_, From_, To_] := Lookup[Run1[<|"op" -> "hyperflint", "expr" -> Expr, "vars" -> {"x"}, "vars_int" -> {"x"},
      "vars_int_from" -> {From}, "vars_int_to" -> {To}, "check_divergences" -> True, "algebraic_letters" -> True,
      "canonical_emission" -> True, "mzv_data_path" -> Global`$MBStandardHyperFLINTData|>], "result", $Failed];
    KeyExistsQ[Run1[<|"op" -> "parse_expr", "expr" -> "x^(2*t+1)", "vars" -> {"x", "t"}|>], "error"] &&
      KeyExistsQ[Run1[<|"op" -> "parse_expr", "expr" -> "x^(2*hfPI)", "vars" -> {"x", "hfPI"}|>], "error"] &&
      Lookup[Run1[<|"op" -> "parse_expr", "expr" -> "x^2^3", "vars" -> {"x"}|>], "canonical", None] === "x^8" &&
      Int1["1/(1-x)^2", "-Infinity", "0"] === {<|"coef" -> "1", "key" -> {}|>} &&
      Int1["1/(1-x)^2", "0", "-Infinity"] === {<|"coef" -> "(-1)", "key" -> {}|>} &&
      Int1["1/(2-x)^2", "-Infinity", "1"] === {<|"coef" -> "1", "key" -> {}|>}]];
  (* R7.5 the reflected half of a last fold integrates the untouched source: the expression of the first fibration carried
     its placeholders, which the reset registry gave to the new radicals, and Sqrt[u]/(1 + x^2 + u) returned LASTFOLD_DONE
     with 0.204 + 0.305 I at u = 1/3 instead of 0.357 *)
  Check1["last folds: the reflected half of the source", Block[{$ContextPath = Prepend[$ContextPath, "PolyLogTools`"]},
    MBAnalytica`Private`WithoutSymbolicSumRules[Module[{D1 = CreateDirectory[], U = Global`psParameter1, X1 = Global`reflectionX,
        S1, Got, Num},
      S1 = Sqrt[U]/(1 + X1^2 + U);
      Export[FileNameJoin[{D1, "requests.json"}], <|"jobs" -> {<|"id" -> "reflection", "request" -> <|"expr" -> ToString[S1, InputForm],
        "vars_int" -> {"reflectionX"}|>, "orders" -> {{"reflectionX"}}|>}|>, "RawJSON"];
      Got = Internal`InheritedBlock[{MBExactLastFold`mbeLastFoldStage1},
        Clear[MBExactLastFold`mbeLastFoldStage1];
        With[{Source = S1}, MBExactLastFold`mbeLastFoldStage1[___] := <|"Status" -> "ok", "S" -> Source, "File" -> "identity",
          "Hash" -> "identity", "RequestHash" -> "identity", "Terms" -> 1|>];
        MBExactLastFold`mbeExactLastFold[D1, "reflection", "Write" -> False, "SplitAtHalf" -> True, "Log" -> (Null &)]];
      Num = If[AssociationQ[Got] && KeyExistsQ[Got, "Value"], MBExactLastFold`Private`makeGnum[1/3][Got["Value"]], $Failed];
      AssociationQ[Got] && Got["Status"] === "LASTFOLD_DONE" && NumericQ[Num] &&
        Abs[Num - N[Sqrt[U/(1 + U)] ArcTan[1/Sqrt[1 + U]] /. U -> 1/3, 40]] < 10^-25 &&
        MBExactLastFold`mbeLastFoldFibrate[Global`lfSq1 X1, X1, 1/2] === <|"Status" -> "FIB_STALE_PLACEHOLDER"|>]]]];
  (* R7.10 the lower bound of a positive denominator comes from the Bernstein terms with coefficients positive on the whole
     domain: 1/(x + (u - 1/2)^2) was certified on 0 < u < 1, but it is 1/x at u = 1/2 *)
  Check1["convergence certificate: a coefficient that vanishes in the domain", With[{X1 = Global`certTestX, U1 = Global`certTestU},
    MBJobConvergence`mbeJobConvergenceCertificate[1/(X1 + (U1 - 1/2)^2), {X1}, "ParameterAssumptions" -> 0 < U1 < 1]["Certified"] === False &&
      MBJobConvergence`mbeJobConvergenceCertificate[1/(1 + X1 + (U1 - 1/2)^2), {X1}, "ParameterAssumptions" -> 0 < U1 < 1]["Certified"] === True &&
      MBJobConvergence`mbeJobConvergenceCertificate[1/(X1 + U1), {X1}, "ParameterAssumptions" -> 0 < U1 < 1]["Certified"] === True]];
  (* R7.8 every code file of the engine, in all its subfolders, is in both code states: the contour validator
     parameter_support/contour_check.py was in neither, and its change changed no key *)
  Check1["code states see the contour validator", Module[{Tmp = CreateDirectory[], D1, St, A, B, O1, O2},
    D1 = FileNameJoin[{Tmp, "SymbolicInt"}];
    CopyDirectory[MBAnalytica`SymbolicInt`Private`$mbtSourceDirectory, D1];
    D1 = D1 <> "/";
    A = MBAnalytica`SymbolicInt`Private`mbtCodeStateOf[D1];
    O1 = If[DownValues[Global`orsCodeStateOf] =!= {}, Global`orsCodeStateOf[D1], None];
    St = OpenAppend[FileNameJoin[{D1, "parameter_support", "contour_check.py"}]];
    WriteString[St, "\n# a change\n"];
    Close[St];
    B = MBAnalytica`SymbolicInt`Private`mbtCodeStateOf[D1];
    O2 = If[DownValues[Global`orsCodeStateOf] =!= {}, Global`orsCodeStateOf[D1], None];
    Quiet[DeleteDirectory[Tmp, DeleteContents -> True]];
    A =!= B && (O1 === None || O1 =!= O2)]];
  (* R7.7 the last folds of a batch: the workers launched by the call are closed on every exit, and the caller's pool keeps
     its kernels and directories, also after a time limit: the launched workers ran on with their jobs after a time limit,
     and the workers of the caller's pool kept the directory of the release *)
  If[DownValues[MBParameterSubtraction`Private`psLastFoldMany] === {},
    Get[FileNameJoin[{MBAnalytica`SymbolicInt`Private`$mbtSourceDirectory, "mbeParameterSubtractionCube.m"}]]];
  Check1["last-fold workers: closed after a time limit, a pool untouched", Module[{Fix = CreateDirectory[], Script, Kernel1, Own,
      Launched, Pool, Dirs0, Dirs1, R2, R3, Dirs3, Ok},
    Export[FileNameJoin[{Fix, "load_standard.m"}], StringJoin["MBExactLastFold`mbeExactLastFold[d_, f_, ___] := (Put[$ProcessID, ",
      "FileNameJoin[{\"", Fix, "\", \"worker_\" <> ToString[$ProcessID] <> \".pid\"}]]; If[FileExistsQ[FileNameJoin[{\"", Fix,
      "\", \"slow\"}]], Pause[90]]; <|\"Status\" -> \"FAKE\", \"Job\" -> f|>);"], "Text"];
    (* a. without a pool, in a fresh kernel: the workers launched by the call do not survive a time limit *)
    Script = FileNameJoin[{Fix, "own.wls"}];
    Export[Script, StringJoin["Get[\"", FileNameJoin[{MBAnalytica`SymbolicInt`Private`$mbtSourceDirectory, "mbeParameterSubtractionCube.m"}],
      "\"];\nGlobal`$MBStandardDir = \"", Fix, "\"; Global`mbtSubkernelCapDynamic[] := 2; Global`$psLastFoldWorkers = 2;\n",
      "Put[1, FileNameJoin[{\"", Fix, "\", \"slow\"}]];\n",
      "r = TimeConstrained[MBParameterSubtraction`Private`psLastFoldMany[\"u\", {\"a\", \"b\"}, \"u\", 120, 120], 20, \"TIMEDOUT\"];\n",
      "Pause[2];\npids = Get /@ FileNames[\"worker_*.pid\", \"", Fix, "\"];\n",
      "alive = Select[pids, RunProcess[{\"kill\", \"-0\", ToString[#]}][\"ExitCode\"] === 0 &];\n",
      "Put[{r, Length[Kernels[]], Length[pids], alive}, \"", FileNameJoin[{Fix, "own.m"}], "\"];\n"], "Text"];
    Kernel1 = SelectFirst[{FileNameJoin[{$InstallationDirectory, "Executables", "WolframKernel"}],
      FileNameJoin[{$InstallationDirectory, "MacOS", "WolframKernel"}], First[$CommandLine]}, FileExistsQ];
    RunProcess[{Kernel1, "-noprompt", "-script", Script}];
    Own = Quiet[Check[Get[FileNameJoin[{Fix, "own.m"}]], $Failed]];
    Quiet[DeleteFile[FileNameJoin[{Fix, "slow"}]]];
    Scan[DeleteFile, FileNames["worker_*.pid", Fix]];
    (* b. the caller's pool keeps its kernels and directories after a normal run and after a time limit, idle at once *)
    Block[{Global`$MBStandardDir = Fix, Global`mbtSubkernelCapDynamic, Global`$psLastFoldWorkers = 2, Global`$psLastFoldSerial = False},
      Global`mbtSubkernelCapDynamic[] := 2;
      Launched = If[Kernels[] === {}, LaunchKernels[2], {}];
      Pool = Kernels[];
      Dirs0 = ParallelEvaluate[Directory[]];
      R2 = MBParameterSubtraction`Private`psLastFoldMany["unused", {"a", "b", "c"}, "unused", 60, 60];
      Dirs1 = ParallelEvaluate[Directory[]];
      Put[1, FileNameJoin[{Fix, "slow"}]];
      R3 = TimeConstrained[MBParameterSubtraction`Private`psLastFoldMany["unused", {"a", "b"}, "unused", 120, 120], 20, "TIMEDOUT"];
      Dirs3 = TimeConstrained[ParallelEvaluate[Directory[]], 30, "BUSY"];
      DeleteFile[FileNameJoin[{Fix, "slow"}]];
      Ok = Own === {"TIMEDOUT", 0, 2, {}} && Sort[Keys[R2]] === {"a", "b", "c"} && Kernels[] === Pool && Dirs0 === Dirs1 &&
        R3 === "TIMEDOUT" && Dirs3 === Dirs0 && Kernels[] === Pool;
      If[Launched =!= {}, CloseKernels[Launched]]];
    Ok]];
  (* T1. the highest requested order of a parameter tower whose block has a pole: the prefactor of the block was expanded to
     eps^hi only, so that its eps^(hi + 1) term times the 1/eps of 3F2({-1 + e, -1 + 3 e, -4 + 5 e}; {e, -2 + 4 e}; -1) was
     missing, and the light-split records of CosmoTreeMB with a delta^-2 pole were wrong at exactly the highest requested
     order (bug report of 2026-11-17).  This is the residue of that record; its eps^0 term is 3.4571648675665447953... at
     the point of the report, from the closure through eps^1 *)
  If[MethodQ["Subtraction"],
    Check1["parameter tower: the highest order with a block pole", Module[{E1 = Symbol["PolyLogTools`\[Epsilon]"],
        U2 = Global`u2, U3 = Global`u3, U4 = Global`u4, Z1 = Global`z1, Term, R0, R1, Pt, C0, C1},
      Term = MB`MBint[Pi^(3/2) U2^(-3/2 + E1) U3^(-3/2 + E1) U4^(-3/2 + E1) Gamma[-Z1] Gamma[3 - 2 E1]^4 Gamma[2 + Z1 - E1]*
        Gamma[Z1 + 2 E1] Gamma[-1 + Z1 + 3 E1]/(Gamma[4 + Z1 - 2 E1] Gamma[2 - E1]^4 Gamma[1 + Z1 + 2 E1]), {{E1 -> 0}, {Z1 -> 3/2}}];
      R0 = MBParameterSubtraction`Private`towerTerm[Term, E1, -3, 0, {U2, U3, U4}, 600, False];
      R1 = MBParameterSubtraction`Private`towerTerm[Term, E1, -3, 1, {U2, U3, U4}, 600, False];
      Pt = {U2 -> 9/10, U3 -> 4/5, U4 -> 3/5};
      AssociationQ[R0] && AssociationQ[R1] && (
        C0 = MBAnalytica`Private`NumericValue[Coefficient[Expand[R0["Expression"]], E1, 0] /. Pt];
        C1 = MBAnalytica`Private`NumericValue[Coefficient[Expand[R1["Expression"]], E1, 0] /. Pt];
        NumericQ[C0] && NumericQ[C1] && Abs[C0 - C1] < 10^-15 && Abs[C0 - 3.4571648675665447953] < 10^-12)]];
    (* the record itself: its delta^0 coefficient with delta^0 and with delta^1 the highest requested order *)
    Check1["light-split record: the same delta^0 with one order more", Module[{U2 = Global`u2, U3 = Global`u3, U4 = Global`u4,
        U5 = Global`u5, Z1 = Global`z1, Z2 = Global`z2, ZA = Global`za, ZB = Global`zb, ZC = Global`zc, ZD = Global`zd, D1 = Global`delta,
        Rec, V0, V1, Num0},
      Rec = 2^(3 + 3 (1 - D1) - 4 (3/2 - D1) - D1) Pi^(3/2) U2^(-3/2 - ZB) U3^(-3/2 - ZC) U4^(-3/2 - ZD) U5^Z2 Gamma[-Z1]*
        Gamma[2 - D1 + Z1] Gamma[-Z2] Gamma[-ZA] Gamma[3 - D1 + ZA] Gamma[D1 + ZA] Gamma[-ZB] Gamma[3 - D1 + ZB] Gamma[D1 + ZB]*
        Gamma[-ZC] Gamma[3 - D1 + ZC] Gamma[D1 + ZC] Gamma[-D1 + Z1 + Z2 - ZB - ZC - ZD] Gamma[-1 - D1 + Z1 + Z2 - ZA - ZB - ZC - ZD]*
        Gamma[-ZD] Gamma[3 - D1 + ZD] Gamma[D1 + ZD]/(Gamma[2 - D1]^4 Gamma[D1]^4 Gamma[4 - 2 D1 + Z1]*
        Gamma[1 - D1 + Z1 + Z2 - ZB - ZC - ZD]);
      V0 = MBEvaluate[Rec, {U2, U3, U4, U5}, {D1, 0}, Method -> "Subtraction"];
      V1 = MBEvaluate[Rec, {U2, U3, U4, U5}, {D1, 1}, Method -> "Subtraction"];
      Num0[V_] := MBAnalytica`Private`NumericValue[Coefficient[Expand[If[Head[V] === ConditionalExpression, First[V], V]], D1, 0] /.
        {U2 -> 9/10, U3 -> 4/5, U4 -> 3/5, U5 -> 13/20}];
      NumericQ[Num0[V0]] && NumericQ[Num0[V1]] && Abs[Num0[V0] - Num0[V1]] < 10^-12 && Abs[Num0[V1] - 22.862253212445644] < 10^-9]]]];

(* the review of 6aa6797 (2026-11-25) *)
(* V1. the piece workers never load HarmonicSums: configure_runtime.m puts the RISC folder on their $Path, and the core's
   optional HarmonicSums fast path, switched off in the main kernel only, served wrong values in the workers of an
   installation with the summation packages: Gamma[-z] Gamma[1 + z]/(1 + z) came out as 0 instead of Log[2], and the eps^0
   of the Gamma ratio below was dropped *)
If[MethodQ["ExpandInt"],
  Check1["ExpandInt: a rational factor, with the summation packages on the path of the workers",
    MBEvaluate[Gamma[-z] Gamma[1 + z]/(1 + z), {ep, 0}, Method -> "ExpandInt"] === Log[2]];
  Check1["ExpandInt: the eps^0 of a Gamma ratio, with the summation packages on the path of the workers",
    Simplify[MBEvaluate[Gamma[-z] Gamma[1 + z] Gamma[1 + ep + z]/Gamma[2 + z], {ep, 1}, Method -> "ExpandInt"] -
      (Log[2] - ep (EulerGamma Log[2] + Log[2]^2/2))] === 0]];
(* V2. the zero integrand has the zero expansion (it gave $Failed) *)
Check1["the zero integrand", MBEvaluate[0, {ep, 0}] === 0];
(* V3. a polygamma function of the integration variable is refused with its own message (MBresolve finds no contours
   for it, and the message said that the leading pole could not be determined); one free of it is a factor as any other *)
(* the handler sees the message held: Hold keeps MBEvaluate::polygamma of the pattern from evaluating to its text *)
Check1["a polygamma function of the integration variable is refused", Module[{Seen = False, R},
  R = Internal`HandlerBlock[{"Message", Function[M, If[MatchQ[M, Hold[Message[MBEvaluate::polygamma, ___], _]], Seen = True]]},
    MBEvaluate[Gamma[-z] Gamma[1 + ep + z]^2 PolyGamma[0, 1 + ep + z]/Gamma[2 + ep + z], {ep, 0}]];
  R === $Failed && Seen]];
If[MethodQ["SymbolicSum"],
  Check1["a polygamma function free of the integration variable", Simplify[
    MBEvaluate[PolyGamma[0, 1 + ep] Gamma[-z] Gamma[1 + z] x^z, {ep, 1}, Method -> "SymbolicSum"] -
      (-EulerGamma + ep Pi^2/6)/(1 + x), 0 < x < 1] === 0]];
(* V4. HypExp gives wrong coefficients, without its failure marker, for a hypergeometric function with an upper parameter
   that tends to a negative half-integer and a lower parameter that tends to an integer, and puts its marker on one
   coefficient only, with the coefficients below it set to zero; its wrapper (mbeFlagGuard.m) refuses both, and expands
   the other blocks as before.  The integer block is compared with a Cauchy integral on a circle in the regulator *)
If[MethodQ["ExpandInt"] || MethodQ["Subtraction"],
  Check1["HypExp guard: a negative half-integer upper and an integer lower parameter are refused", With[{E1 = Symbol["PolyLogTools`\[Epsilon]"]},
    HypExp`HypExp[Hypergeometric2F1[1 - 2 E1, -1/2 - 3 E1/2, -2 - 3 E1, -1/3], E1, 1] === $Failed &&
      HypExp`HypExp[Hypergeometric2F1[-1/2 + E1/2, 1/2 + 3 E1, -2 + E1/2, -1/3], E1, 1] === $Failed &&
      HypExp`HypExp[Hypergeometric2F1[1 - 2 E1, -3/2 + 2 E1, 1 + 2 E1, -1/3], E1, 1] === $Failed]];
  Check1["HypExp guard: an integer block is expanded as before", With[{E1 = Symbol["PolyLogTools`\[Epsilon]"]},
    Module[{Q = Hypergeometric2F1[1, 1 + E1, -1 + E1, -1/3], R, Pts, Vals, Ref},
      R = HypExp`HypExp[Q, E1, 1];
      Pts = Table[(1/40) Exp[2 Pi I J/64], {J, 0, 63}];
      Vals = Map[N[Q /. E1 -> #, 50] &, Pts];
      Ref = Table[Total[Vals Pts^(-K)]/64, {K, -1, 1}];
      R =!= $Failed && FreeQ[R, HypExp`$HypExpFailed] &&
        Max[Abs[N[Table[Coefficient[Expand[Normal[R]], E1, K], {K, -1, 1}], 30] - Ref]] < 10^-20]]]];
(* V5. the one-fold tower of the Subtraction method with such a block: Gamma(a) Gamma(b) 2F1~(a, b; c; -x) with
   a = -1/2 + e/2, b = 1/2 + 3 e, c = -2 + e/2 came out as 0 at e^0 (its value at x = 1/3 is -0.0144845180238645008605,
   also from the contour integral of MB.m); now it is that value or the order is omitted *)
If[MethodQ["Subtraction"],
  Check1["Subtraction: a 2F1 block with a negative half-integer upper and an integer lower parameter", Module[{R},
    R = MBEvaluate[x^z Gamma[-z] Gamma[-1/2 + ep/2 + z] Gamma[1/2 + 3 ep + z]/Gamma[-2 + ep/2 + z], {ep, 0}, Method -> "Subtraction"];
    R === $Failed || Abs[MBAnalytica`Private`NumericValue[Coefficient[Expand[If[Head[R] === ConditionalExpression, First[R], R]], ep, 0] /.
      x -> 1/3] + 0.0144845180238645008605] < 10^-15]]];
(* V6. the engine runs without the subkernels of the SymbolicSum method, which carry the summation packages and their
   rules for System symbols: after an engine call no running subkernel has HarmonicSums loaded *)
If[MethodQ["Subtraction"] && MethodQ["SymbolicSum"],
  Check1["no subkernel with the summation packages after an engine call", Module[{R, Left},
    R = MBEvaluate[Gamma[-z] Gamma[1 + z] x^z, {ep, 0}, Method -> "Subtraction"];
    Left = If[Kernels[] === {}, {}, Quiet[ParallelEvaluate[MemberQ[$Packages, "HarmonicSums`"]]]];
    Simplify[R - 1/(1 + x), 0 < x < 1] === 0 && ListQ[Left] && ! MemberQ[Left, True]]]];
(* V7. the Euler boundary subtraction of the Subtraction route skips the empty-contour residues, which the counter-terms of
   its Euler cubes are to reproduce; with no counter-term their coefficients were lost (the eps^-2 and eps^-1 of a second
   Barnes lemma came out as 0).  A convergent one-fold residue (no counter-term) next to an empty-contour residue with a
   pole: the order of the pole is refused, not returned without it *)
If[MethodQ["Subtraction"],
  Check1["Subtraction route: an empty-contour residue that no counter-term reproduces is not dropped", Module[{E1, List1, R, W},
    (* a call without kinematic variables first: the route is defined by the main body of the engine *)
    W = MBEvaluate[Gamma[-z] Gamma[1 + z]^2/Gamma[2 + z], {ep, 0}, Method -> "Subtraction"];
    E1 = Symbol["PolyLogTools`\[Epsilon]"];
    List1 = {MB`MBint[Gamma[E1], {{E1 -> 0}, {}}],
      MB`MBint[Gamma[-z] Gamma[1 + z]^2/Gamma[2 + z], {{E1 -> 0}, {z -> -1/2}}]};
    R = Quiet[MBAnalytica`SymbolicInt`Private`mbtSubtractionRoute[List1, E1, -1, -1, 1, False, False, False]];
    W === Log[2] && R === {$Failed}]]];

(* the review of 872a50e (2026-12-03) *)
(* W1. the HypExp guard compares every coefficient with a tolerance of its own, on circles inside the nearest other
   singularity of the block.  One tolerance, 10^-12 of the largest coefficient, served all of them: after ep -> ep/10^14
   the wrong coefficient 0.954 of ep^0 of 2F1(1 - 2 ep, -1/2 - 3 ep/2; -2 - 3 ep; -1/3), whose value is 0.915, was
   accepted next to its pole of size 10^11.  The poles of a lower parameter were sought among its first 13 values only:
   for -20 + 100 ep the circle reached past the poles at ep = 1/100 and -1/100.  The decisions do not depend on the scale
   of the regulator: after ep -> 10^-14 ep and ep -> 10^14 ep the right block of that class at the argument 1 (Gauss's
   sum) is accepted with the coefficients of its closed form, and the wrong block is refused *)
If[MethodQ["ExpandInt"] || MethodQ["Subtraction"],
  Check1["HypExp guard: a wrong coefficient next to a large pole is refused", With[{E1 = Symbol["PolyLogTools`\[Epsilon]"]},
    HypExp`HypExp[Hypergeometric2F1[1 - 2 E1/10^14, -1/2 - 3 E1/(2 10^14), -2 - 3 E1/10^14, -1/3], E1, 1] === $Failed]];
  Check1["HypExp guard: every coefficient against a tolerance of its own", With[{E1 = Symbol["PolyLogTools`\[Epsilon]"]},
    Module[{F, S},
      F = Gamma[E1/10^14] (4/3)^(E1/10^14 - 2);
      S = Normal[Series[F, {E1, 0, 1}]];
      TrueQ[Global`mbeHypExpCheck[F, E1, S, 1]] && ! TrueQ[Global`mbeHypExpCheck[F, E1, S + 1/25, 1]]]]];
  Check1["HypExp guard: the nearest pole of a lower parameter", With[{E1 = Symbol["PolyLogTools`\[Epsilon]"]},
    AllTrue[{2, 20, 100}, First[Global`mbeHypExpSingularities[Hypergeometric2F1[-1/2 + E1, 1, -# + 100 E1, -1/3], E1]] === 1/100 &]]];
  Check1["HypExp guard: the same decisions after the regulator is scaled by 10^-14 and 10^14",
    With[{E1 = Symbol["PolyLogTools`\[Epsilon]"]}, Module[{Right, Wrong, Exact, Descaled},
      Right[C1_] := Hypergeometric2F1[-5/2 - 3 C1 E1, -3/2 - 5 C1 E1/2, -1 - 3 C1 E1/2, 1];
      Wrong[C1_] := Hypergeometric2F1[1 - 2 C1 E1, -1/2 - 3 C1 E1/2, -2 - 3 C1 E1, -1/3];
      Exact = Normal[Series[Gamma[-1 - 3 E1/2] Gamma[3 + 4 E1]/(Gamma[3/2 + 3 E1/2] Gamma[1/2 + E1]), {E1, 0, 2}]];
      Descaled[C1_] := With[{R1 = HypExp`HypExp[Right[C1], E1, 2]},
        If[FreeQ[R1, $Failed], Expand[Normal[R1] /. E1 -> E1/C1], $Failed]];
      AllTrue[{1/10^14, 1, 10^14}, Function[C1, With[{D1 = Descaled[C1]},
        D1 =!= $Failed && Max[Abs[N[Table[Coefficient[Expand[D1 - Exact], E1, K1], {K1, -1, 2}], 30]]] < 10^-20]]] &&
        AllTrue[{1/10^14, 10^14}, HypExp`HypExp[Wrong[#], E1, 1] === $Failed &]]]]];
(* W2. the sign of a letter of a polylogarithm or of an S-sum at infinity is proved on the whole domain.  The sign at the
   probe point (x = 3/4, y = 1/4) served the closed forms as well, and with x and y in (0, 1) Li2(x - y) and
   S_{1,1}(x - y, 1/2; Infinity) came out right for x > y and wrong for x < y.  Now they are refused on that domain and
   right on either side of x = y *)
If[MethodQ["SymbolicSum"],
  Check1["SymbolicSum: the sign of a letter is proved on the domain", Block[{$ContextPath = MBAnalytica`Private`SymbolicSumContextPath},
    Module[{X = Global`x, Y = Global`y, H1 = Symbol["HarmonicSums`H"], Conv, Rules, Value, Both, Above, Below, A1, B1, T1, N1, K1,
        Inert},
      Conv[Dom_, Pt_] := Block[{MBAnalytica`SymbolicSum`Private`MBCHScale = {X, Y}, MBAnalytica`SymbolicSum`Private`MBCHProbePoint = Pt,
          MBAnalytica`SymbolicSum`Private`MBCHDomain = Dom, MBAnalytica`SymbolicSum`Private`MBCHPhaseUsed = False},
        {MBAnalytica`SymbolicSum`Private`LiWordToH[{2}, {X - Y}], MBAnalytica`SymbolicSum`Private`SumInfToH[{1, 1}, {X - Y, 1/2}]}];
      (* H at 1 from its iterated integrals, f_a(t) = 1/(|a| - Sign[a] t), independently of HarmonicSums: H becomes an inert
         head before the point is put in *)
      Rules = {Inert[0, A1_?NumericQ, 1] :> Sign[A1] PolyLog[2, 1/A1],
        Inert[A1_?NumericQ, B1_?NumericQ, 1] /; A1 != 0 && B1 != 0 :>
          NIntegrate[-Sign[B1] Log[1 - T1/B1]/(Abs[A1] - Sign[A1] T1), {T1, 0, 1}, WorkingPrecision -> 30]};
      Value[R_, Pt_] := N[((R /. H1 -> Inert) /. Pt) /. Rules, 20];
      Both = Conv[0 < X < 1 && 0 < Y < 1, {3/4, 1/4}];
      Above = Conv[0 < Y < X < 1, {3/4, 1/4}];
      Below = Conv[0 < X < Y < 1, {1/4, 3/4}];
      Both[[1]] === $Failed && ! FreeQ[Both[[2]], MBAnalytica`SymbolicSum`Private`SignUnproved] &&
        AllTrue[{{Above, {X -> 3/4, Y -> 1/4}}, {Below, {X -> 1/4, Y -> 3/4}}}, Function[C1,
          FreeQ[C1[[1]], $Failed | MBAnalytica`SymbolicSum`Private`SignUnproved] &&
          Abs[Value[C1[[1, 1]], C1[[2]]] - N[PolyLog[2, X - Y] /. C1[[2]], 20]] < 10^-15 &&
          Abs[Value[C1[[1, 2]], C1[[2]]] - N[Sum[((X - Y) /. C1[[2]])^N1/N1 Sum[(1/2)^K1/K1, {K1, 1, N1}], {N1, 1, 200}], 20]] < 10^-15]]]]]];
(* W4. the dependency check chooses the executables as the engine does: a location set in the session,
   $MBStandardHyperFLINTBinary or $MBStandardPythonExecutable, wins, else config.m, else the build of make.  The check
   ignored the two settings and reported a pinned, working HyperFLINT missing when the build in dep/ was absent *)
If[MethodQ["ExpandInt"] || MethodQ["Subtraction"],
  Check1["dependency check: the executables pinned in the session and in config.m", Module[{Root = CreateDirectory[], Bin, Py,
      PyOk, In0, In1, Res},
    Bin = MBAnalytica`Private`HyperFLINTPath[];
    Py = MBAnalytica`Private`PythonPath[];
    PyOk = Quiet[Check[RunProcess[{Py, "-c", "import numpy, scipy, sympy"}, "ExitCode"], 1]] === 0;
    Res = Block[{MBAnalytica`Private`PackageRoot = Root, Global`$MBStandardHyperFLINTBinary, Global`$MBStandardPythonExecutable},
      {(* nothing pinned, no config.m and no build in this folder *)
       In0 = MBAnalytica`Private`DependencyInputs[];
       {MBAnalytica`Private`HyperFLINTRunsQ[], MBAnalytica`Private`PythonPath[]},
       (* pinned *)
       Global`$MBStandardHyperFLINTBinary = Bin; Global`$MBStandardPythonExecutable = Py;
       In1 = MBAnalytica`Private`DependencyInputs[];
       {MBAnalytica`Private`HyperFLINTPath[] === Bin, MBAnalytica`Private`HyperFLINTRunsQ[],
        MBAnalytica`Private`PythonPath[] === If[FileExistsQ[Py], Py, "python3"], MBAnalytica`Private`PythonReadyQ[] === PyOk,
        In1 =!= In0},
       (* a pinned file that does not exist is passed over *)
       Global`$MBStandardHyperFLINTBinary = FileNameJoin[{Root, "absent"}]; MBAnalytica`Private`HyperFLINTRunsQ[],
       (* config.m: its file wins over the build, a file that does not exist does not *)
       Global`$MBStandardHyperFLINTBinary =.;
       Put[<|"HyperFLINT" -> Bin|>, FileNameJoin[{Root, "config.m"}]];
       {MBAnalytica`Private`HyperFLINTPath[] === Bin, MBAnalytica`Private`HyperFLINTRunsQ[]},
       Put[<|"HyperFLINT" -> FileNameJoin[{Root, "moved", "hyperflint"}]|>, FileNameJoin[{Root, "config.m"}]];
       MBAnalytica`Private`HyperFLINTPath[] === FileNameJoin[{Root, "dep", "IntVolFLINT", "bin", "hyperflint"}]}];
    Quiet[DeleteDirectory[Root, DeleteContents -> True]];
    Res === {{False, "python3"}, {True, True, True, True, True}, False, {True, True}, True}]]];
(* W5. make links mimalloc, an optional allocator of HyperFLINT, only when Homebrew has installed version 3.3 or later:
   brew --prefix mimalloc names a prefix also when the formula is absent, which turned the allocator on and made cmake
   fail.  The makefile of macOS is read (make -pn) with a brew that reports no mimalloc, an old one or a new one *)
Check1["make: mimalloc only when version 3.3 or later is installed", Module[{Dir = CreateDirectory[], Brew, Run1, Res},
  Brew[Versions_] := (Export[FileNameJoin[{Dir, "brew"}], StringJoin["#!/bin/sh\n",
      "case \"$*\" in\n",
      "  \"--prefix mimalloc\") echo ", Dir, "/no_such_prefix/mimalloc ;;\n",
      "  \"list --versions mimalloc\") ", If[Versions === "", "exit 1", "echo \"mimalloc " <> Versions <> "\""], " ;;\n",
      "  --prefix*) echo ", Dir, "/prefix ;;\n",
      "  *) exit 1 ;;\n",
      "esac\n"], "Text"];
    RunProcess[{"chmod", "+x", FileNameJoin[{Dir, "brew"}]}]);
  Run1[Versions_] := Module[{Out},
    Brew[Versions];
    Out = RunProcess[{"make", "-pn", "-C", TestRoot, "check", "OS=Darwin"},
      ProcessEnvironment -> Join[Association[GetEnvironment[]], <|"PATH" -> Dir <> ":" <> Environment["PATH"]|>]];
    StringCases[Out["StandardOutput"], RegularExpression["(?m)^MIMALLOC := (\\w+)$"] -> "$1"]];
  Res = Map[Run1, {"", "2.1.7", "3.2.9", "3.3.1", "2.1.7 3.10.0_1"}];
  Quiet[DeleteDirectory[Dir, DeleteContents -> True]];
  Res === {{"OFF"}, {"OFF"}, {"OFF"}, {"ON"}, {"ON"}}]];
(* W6. the binomial integral with any positive rational offset that is not an integer, when its prefactor cancels
   Gamma(a), and the one without a power, X = 1: the general summation did not end in 35 s for
   Gamma[-z] Gamma[1/100 + ep + z] x^z/Gamma[1/100 + ep] = (1 + x)^(-1/100 - ep) and for
   Gamma[-z] Gamma[3/2 + 100 ep + z] = Gamma(3/2 + 100 ep) 2^(-3/2 - 100 ep) *)
If[MethodQ["SymbolicSum"],
  Check1["binomial integral with the normalized offset 1/100", With[{T = AbsoluteTiming[MBEvaluate[Gamma[-z] Gamma[1/100 + ep + z] x^z/
      Gamma[1/100 + ep], {ep, 2}, Method -> "SymbolicSum", Complex -> True, ParameterAssumptions -> 0 < x < 1]]},
    T[[1]] < 30 && Simplify[T[[2]] - Normal[Series[(1 + x)^(-1/100 - ep), {ep, 0, 2}]]] === 0]];
  Check1["binomial integral with the normalized offset 7/3 - 2 ep", With[{R = MBEvaluate[Gamma[-z] Gamma[7/3 - 2 ep + z] x^z/
      Gamma[7/3 - 2 ep], {ep, 1}, Method -> "SymbolicSum", Complex -> True, ParameterAssumptions -> 0 < x < 1]},
    Simplify[R - Normal[Series[(1 + x)^(-7/3 + 2 ep), {ep, 0, 1}]]] === 0]];
  Check1["binomial integral without a power", With[{R = MBEvaluate[Gamma[-z] Gamma[3/2 + 100 ep + z], {ep, 1},
      Method -> "SymbolicSum", Complex -> True]},
    Simplify[R - FunctionExpand[Normal[Series[Gamma[3/2 + 100 ep] 2^(-3/2 - 100 ep), {ep, 0, 1}]]]] === 0]];
  Check1["binomial class: an offset that is not a half-integer only with its Gamma function cancelled",
    With[{Q = MBAnalytica`OneFoldHyp`Private`BinomialQ},
      AssociationQ[Q[Gamma[-z] Gamma[1/3 + ep + z] x^z/Gamma[1/3 + ep], ep]] &&
        AssociationQ[Q[Gamma[-z] Gamma[1/3 + ep + z] x^z (1/3 + ep)/Gamma[4/3 + ep], ep]] &&
        AssociationQ[Q[Gamma[-z] Gamma[3/2 + 100 ep + z], ep]] &&
        Q[Gamma[-z] Gamma[1/3 + ep + z] x^z, ep] === $Failed && Q[Gamma[-z] Gamma[1/3 + ep + z] x^z/Gamma[1/3 + 2 ep], ep] === $Failed &&
        Q[Gamma[-z] Gamma[-1/3 + ep + z] x^z/Gamma[-1/3 + ep], ep] === $Failed && Q[Gamma[-z] Gamma[1/3 + ep + z], ep] === $Failed &&
        Q[Gamma[-z] Gamma[1/3 + ep + z] x^z y^z/Gamma[1/3 + ep], ep] === $Failed]]];
(* W3. MBEvaluate leaves the subkernels of the caller alone: it records them (Global`$MBAnalyticaCallerKernels), loads
   nothing into them, sends them no work and closes only its own.  The SymbolicSum method loaded HarmonicSums into them,
   and the engine, which closes every subkernel with HarmonicSums before it runs, then closed them: an ExpandInt call
   after a SymbolicSum call left no subkernel of the caller.  Sigma's nullspace solver, which SymbolicSum calls, loaded
   Sigma and HarmonicSums into a pool that the caller launched after a first SymbolicSum call (review of 872a50e).  The
   package's own subkernels with HarmonicSums are still closed before the engine runs.  First the reproduction of the
   review in a fresh kernel, whose subkernel runs before MBAnalytica loads the summation packages; then, in this kernel,
   the package's own subkernels through a call, a time limit and an abort, and a pool of the caller through every method
   and a time limit and an abort of each kind of method *)
If[MethodQ["SymbolicSum"] && MethodQ["ExpandInt"],
  Check1["caller subkernels in a fresh kernel: SymbolicSum, then ExpandInt", Module[{Dir = CreateDirectory[], Script, Kernel1, Out},
    Script = FileNameJoin[{Dir, "callers.wls"}];
    Export[Script, StringJoin[
      "Global`$KernelLaunch = 2;\nGlobal`$MBAnalyticaCacheDirectory = \"", FileNameJoin[{Dir, "cache"}], "\";\n",
      "Get[\"", FileNameJoin[{TestRoot, "MBAnalytica.wl"}], "\"];\n",
      "Pool = LaunchKernels[1];\nParallelEvaluate[auditCallerSentinel = 123, Pool];\n",
      "State[] := ParallelEvaluate[{$ProcessID, auditCallerSentinel, $Packages}, Pool];\n",
      "State0 = State[];\nB = Gamma[-z] Gamma[1 - z] Gamma[1 + z]^2;\n",
      "R1 = MBEvaluate[B, {ep, 0}, Method -> \"SymbolicSum\", Complex -> True];\n",
      "S1 = SubsetQ[Kernels[], Pool] && State[] === State0;\n",
      "R2 = MBEvaluate[B, {ep, 0}, Method -> \"ExpandInt\", Complex -> True];\n",
      "S2 = SubsetQ[Kernels[], Pool] && State[] === State0;\n",
      "Print[StringJoin[\"W3RESULT \", ToString[{R1, S1, R2, S2}, InputForm]]];\nCloseKernels[];\n"], "Text"];
    Kernel1 = SelectFirst[{FileNameJoin[{$InstallationDirectory, "Executables", "WolframKernel"}],
      FileNameJoin[{$InstallationDirectory, "MacOS", "WolframKernel"}], First[$CommandLine]}, FileExistsQ];
    Out = RunProcess[{Kernel1, "-noprompt", "-script", Script}];
    Quiet[DeleteDirectory[Dir, DeleteContents -> True]];
    StringContainsQ[Out["StandardOutput"], "W3RESULT {1/2, True, 1/2, True}"]]]];
If[MethodQ["SymbolicSum"] && MethodQ["ExpandInt"] && MethodQ["Subtraction"],
  Module[{B = Gamma[-z] Gamma[1 - z] Gamma[1 + z]^2, W = Global`w, U = Global`u, V = Global`v, LongF1, LongF1Q, Stopped,
      Outcome, R, Own, Pool, State, State0, Same, NoOwn},
    (* the Appell function F1(ep; b1 ep, b2 ep; 1 + ep; -u, -v) = 1 + ep^2 (b1 Li2(-u) + b2 Li2(-v)) + O(ep^3), from the
       double series term by term (the terms with both indices positive are of order ep^3).  SymbolicSum and ExpandInt
       evaluate it through ep^2 in seconds, so that the time limits and aborts of review 8 came after the end of their
       calls and tested nothing (review of 872a50e).  SymbolicSum takes more than five minutes through ep^3, and ExpandInt
       about 40 seconds through ep^4 (wrk1), so that a limit of 10 to 20 seconds falls in the middle of the work.  No
       other test evaluates b1 = 2 or 3 or b2 = 2 or 3, and each interrupted call has its own pair: a cached value would
       come back before the limit (SymbolicSum keeps the structures it solved, the same for every pair, but through ep^3
       the work left is still minutes) *)
    LongF1[B1_, B2_] := Gamma[1 + ep]/(Gamma[ep] Gamma[B1 ep] Gamma[B2 ep]) Gamma[-s] Gamma[-t] Gamma[ep + s + t]*
      Gamma[B1 ep + s] Gamma[B2 ep + t]/Gamma[1 + ep + s + t] U^s V^t;
    (* G(0, a; x) = -Li2(x/a), exactly: NumericValue needs the engine's evaluator of G, which a kernel that has called
       only SymbolicSum does not have *)
    LongF1Q[R1_, B1_, B2_] := With[{E1 = Expand[If[Head[R1] === ConditionalExpression, First[R1], R1] /.
        Symbol["PolyLogTools`G"][0, A_ /; A =!= 0, X_] :> -PolyLog[2, X/A]]},
      Coefficient[E1, ep, 0] === 1 && Coefficient[E1, ep, 1] === 0 && FreeQ[Coefficient[E1, ep, 2], ep] &&
        TrueQ[Abs[N[(Coefficient[E1, ep, 2] - B1 PolyLog[2, -U] - B2 PolyLog[2, -V]) /. {U -> 1/3, V -> 1/5}, 30]] < 10^-20]];
    SetAttributes[Stopped, HoldFirst];
    Stopped[Expr_, Secs_, "Time"] := TimeConstrained[Expr, Secs, $TimedOut];
    (* the scheduled abort is removed however the call ends, also by a time limit around it *)
    Stopped[Expr_, Secs_, "Abort"] := Module[{Task},
      Task = SessionSubmit[ScheduledTask[Abort[], {Quantity[Secs, "Seconds"], 1}]];
      WithCleanup[CheckAbort[Expr, $Aborted], Quiet[TaskRemove[Task]]]];
    (* an abort ends the call, or a step of the method takes it for its own failure (SymbolicSum's SafeEval, the
       engine's guards) and the call goes on: its result is then complete and correct, or an order is reported
       unevaluated (MBEvaluate::open).  With subkernels of the caller running, SymbolicSum solves in this kernel, where
       every step takes an abort for its own failure, and the call goes on for minutes: a time limit ends it here *)
    Outcome[R1_, B1_, B2_] := R1 === $Aborted || R1 === "open" || LongF1Q[R1, B1, B2];
    (* the package's own subkernels: a call completes in them; stopped by a time limit or by an abort they are closed
       (they would go on with the call's work, and the evaluations it had queued would run on the next subkernels
       launched), and SymbolicSum launches its own again.  This session's subkernels so far are closed first *)
    CloseKernels[];
    Check1["own subkernels: SymbolicSum completes in them",
      LongF1Q[MBEvaluate[LongF1[2, 1], {U, V}, {ep, 2}, Method -> "SymbolicSum"], 2, 1] && Kernels[] =!= {}];
    Check1["own subkernels: a time limit closes them, then SymbolicSum again",
      Stopped[MBEvaluate[LongF1[1, 2], {U, V}, {ep, 3}, Method -> "SymbolicSum"], 15, "Time"] === $TimedOut && Kernels[] === {} &&
        MBEvaluate[B, {ep, 0}, Method -> "SymbolicSum", Complex -> True] === 1/2];
    Check1["own subkernels: an abort, then SymbolicSum again",
      (R = Stopped[Check[MBEvaluate[LongF1[3, 1], {U, V}, {ep, 3}, Method -> "SymbolicSum"], "open", MBEvaluate::open], 15,
          "Abort"];
        Outcome[R, 3, 1] && (R =!= $Aborted || Kernels[] === {})) &&
        MBEvaluate[B, {ep, 0}, Method -> "SymbolicSum", Complex -> True] === 1/2];
    Own = Kernels[];
    Check1["caller subkernels: the package's own are recorded", Own =!= {} && SubsetQ[MBAnalytica`Private`OwnedKernels, Own]];
    (* a pool of the caller with a sentinel, through every method, a time limit of each kind of method and an abort *)
    Pool = LaunchKernels[2];
    ParallelEvaluate[Global`mbaCallerSentinel = 17, Pool];
    State[] := ParallelEvaluate[{$ProcessID, Global`mbaCallerSentinel, $Packages, Names["Global`*"]}, Pool];
    State0 = State[];
    Same[] := SubsetQ[Kernels[], Pool] && State[] === State0;
    NoOwn[] := Complement[Kernels[], Pool] === {};
    Check1["caller subkernels: SymbolicSum",
      Simplify[MBEvaluate[Gamma[-z]^2 Gamma[1 + z]^2 W^z, {ep, 0}, Method -> "SymbolicSum", Complex -> True] - Log[W]/(W - 1),
        0 < W < 1] === 0 && Same[] && SubsetQ[MBAnalytica`Private`OwnedKernels, Complement[Kernels[], Pool]]];
    Check1["caller subkernels: ExpandInt, with the package's subkernels with HarmonicSums closed",
      MBEvaluate[B, {ep, 0}, Method -> "ExpandInt", Complex -> True] === 1/2 && Intersection[Kernels[], Own] === {} && Same[]];
    Check1["caller subkernels: Subtraction", Simplify[MBEvaluate[Gamma[-z] Gamma[1 + z] W^z, {ep, 0}, Method -> "Subtraction"] -
      1/(1 + W), 0 < W < 1] === 0 && Same[]];
    Check1["caller subkernels: a time limit of SymbolicSum",
      Stopped[MBEvaluate[LongF1[1, 3], {U, V}, {ep, 3}, Method -> "SymbolicSum"], 20, "Time"] === $TimedOut && Same[] && NoOwn[]];
    Check1["caller subkernels: a time limit of ExpandInt",
      Stopped[MBEvaluate[LongF1[2, 3], {U, V}, {ep, 4}, Method -> "ExpandInt"], 10, "Time"] === $TimedOut && Same[] && NoOwn[]];
    Check1["caller subkernels: an abort of SymbolicSum, then a time limit",
      (R = TimeConstrained[Stopped[Check[MBEvaluate[LongF1[3, 2], {U, V}, {ep, 3}, Method -> "SymbolicSum"], "open",
          MBEvaluate::open], 10, "Abort"], 40, $TimedOut];
        R === $TimedOut || Outcome[R, 3, 2]) && Same[] && NoOwn[]];
    Check1["caller subkernels: an abort of ExpandInt",
      (R = Stopped[Check[MBEvaluate[LongF1[3, 3], {U, V}, {ep, 4}, Method -> "ExpandInt"], "open", MBEvaluate::open], 10,
          "Abort"];
        Outcome[R, 3, 3]) && Same[] && NoOwn[]];
    Check1["caller subkernels: SymbolicSum after the engine", MBEvaluate[B, {ep, 0}, Method -> "SymbolicSum", Complex -> True] === 1/2 &&
      Same[]];
    CloseKernels[Pool]]];
(* W3c. a method load stopped by a time limit or an abort, in a fresh kernel: the loads finish first (aborts and time
   limits are held back until then), the context, the context path, the folder and printing are the caller's again, and
   the next calls of every method are correct.  The second kernel calls from a private context, as a package would:
   the files of the methods created their symbols there.  The calls are read at once, as the code of a package: a name
   read after the first call is the symbol of the context path, Global`v of the methods, not the v of the integral *)
If[MethodQ["SymbolicSum"] && MethodQ["ExpandInt"] && MethodQ["Subtraction"],
  Module[{Run1, Kernel1, F1Text},
    Kernel1 = SelectFirst[{FileNameJoin[{$InstallationDirectory, "Executables", "WolframKernel"}],
      FileNameJoin[{$InstallationDirectory, "MacOS", "WolframKernel"}], First[$CommandLine]}, FileExistsQ];
    F1Text = "Gamma[1 + ep]/Gamma[ep]^3 Gamma[-s] Gamma[-t] Gamma[ep + s + t] Gamma[ep + s] Gamma[ep + t]/Gamma[1 + ep + s + t] u^s v^t";
    Run1[Kind_String, Begin1_String] := Module[{Dir = CreateDirectory[], Script, Out},
      Script = FileNameJoin[{Dir, "loads.wls"}];
      Export[Script, StringJoin[
        "Global`$KernelLaunch = 2;\nGlobal`$MBAnalyticaCacheDirectory = \"", FileNameJoin[{Dir, "cache"}], "\";\n",
        "Get[\"", FileNameJoin[{TestRoot, "MBAnalytica.wl"}], "\"];\n", Begin1, "(\n",
        "SetAttributes[Stopped, HoldFirst];\n",
        If[Kind === "Time", "Stopped[E1_, S1_] := TimeConstrained[E1, S1, $TimedOut];\n",
          "Stopped[E1_, S1_] := Module[{T1}, T1 = SessionSubmit[ScheduledTask[Abort[], {Quantity[S1, \"Seconds\"], 1}]];\n" <>
          "  CheckAbort[With[{V1 = E1}, Quiet[TaskRemove[T1]]; V1], Quiet[TaskRemove[T1]]; $Aborted]];\n"],
        "Ctx0 = {$Context, $ContextPath, Directory[]};\nSame[] := {$Context, $ContextPath, Directory[]} === Ctx0;\n",
        "Unwrap1[X1_] := If[Head[X1] === ConditionalExpression, First[X1], X1];\n",
        "B = Gamma[-z] Gamma[1 - z] Gamma[1 + z]^2;\nF1 = ", F1Text, ";\n",
        (* a two-fold integral, which the one-fold series of OneFoldHyp do not take: the SymbolicSum method loads *)
        "R1 = Unwrap1[Stopped[MBEvaluate[F1, {u, v}, {ep, 0}, Method -> \"SymbolicSum\"], 3]];\nS1 = Same[];\n",
        "Print[\"W3PRINT1\"];\n",
        "R2 = Unwrap1[MBEvaluate[F1, {u, v}, {ep, 0}, Method -> \"SymbolicSum\"]];\n",
        "R3 = Unwrap1[Stopped[MBEvaluate[B, {ep, 0}, Method -> \"ExpandInt\", Complex -> True], 5]];\nS3 = Same[];\n",
        "Print[\"W3PRINT2\"];\n",
        "R4 = Unwrap1[MBEvaluate[B, {ep, 0}, Method -> \"ExpandInt\", Complex -> True]];\n",
        "R5 = Simplify[Unwrap1[MBEvaluate[Gamma[-z] Gamma[1 + z] w^z, {ep, 0}, Method -> \"Subtraction\"]] - 1/(1 + w), 0 < w < 1];\n",
        "R6 = Unwrap1[MBEvaluate[B, {ep, 0}, Method -> \"SymbolicSum\", Complex -> True]];\n",
        "Print[StringJoin[\"W3LOAD \", ToString[{MemberQ[{", If[Kind === "Time", "$TimedOut", "$Aborted"], ", 1}, R1], S1, R2, ",
        "MemberQ[{", If[Kind === "Time", "$TimedOut", "$Aborted"], ", 1/2}, R3], S3, R4, R5, R6, Same[]}, InputForm]]];\n",
        ");\nCloseKernels[];\n"], "Text"];
      Out = RunProcess[{Kernel1, "-noprompt", "-script", Script}];
      Quiet[DeleteDirectory[Dir, DeleteContents -> True]];
      StringContainsQ[Out["StandardOutput"], "W3PRINT1"] && StringContainsQ[Out["StandardOutput"], "W3PRINT2"] &&
        StringContainsQ[Out["StandardOutput"], "W3LOAD {True, True, 1, True, True, 1/2, 0, 1/2, True}"]];
    Check1["a time limit during the first loads of SymbolicSum and the engine", Run1["Time", ""]];
    Check1["an abort during the first loads, from a private context", Run1["Abort", "Begin[\"W3Pkg`Private`\"];\n"]]]];
(* W3d. the summation packages loaded by the caller before the first SymbolicSum call, in a fresh kernel (review of
   872a50e: Sigma puts HarmonicSums` in $Packages with 19 of its symbols, the method took HarmonicSums for loaded, its
   names S, H, L, SinfToL, ... became symbols of its own, and the load aborted).  The method reads the three packages
   again, over themselves: its names reach them, and the calls are correct *)
If[MethodQ["SymbolicSum"],
  Module[{Run1, Kernel1, F1Text, Folder},
    Kernel1 = SelectFirst[{FileNameJoin[{$InstallationDirectory, "Executables", "WolframKernel"}],
      FileNameJoin[{$InstallationDirectory, "MacOS", "WolframKernel"}], First[$CommandLine]}, FileExistsQ];
    Folder = MBAnalytica`Private`RISCFolder[];
    F1Text = "Gamma[1 + ep]/Gamma[ep]^3 Gamma[-s] Gamma[-t] Gamma[ep + s + t] Gamma[ep + s] Gamma[ep + t]/Gamma[1 + ep + s + t] u^s v^t";
    Run1[Pre_List] := Module[{Dir = CreateDirectory[], Script, Out},
      Script = FileNameJoin[{Dir, "risc.wls"}];
      Export[Script, StringJoin[
        "Global`$KernelLaunch = 2;\nGlobal`$MBAnalyticaCacheDirectory = \"", FileNameJoin[{Dir, "cache"}], "\";\n",
        If[StringQ[Folder], "PrependTo[$Path, \"" <> Folder <> "\"];\n", ""],
        Map["Quiet[Get[\"" <> # <> "`\"]];\n" &, Pre],
        "Get[\"", FileNameJoin[{TestRoot, "MBAnalytica.wl"}], "\"];\n",
        "Unwrap1[X1_] := If[Head[X1] === ConditionalExpression, First[X1], X1];\n",
        "F1 = ", F1Text, ";\n",
        "R1 = Unwrap1[MBEvaluate[F1, {u, v}, {ep, 2}, Method -> \"SymbolicSum\"]];\n",
        (* G(0, a; x) = -Li2(x/a) *)
        "R1 = Expand[R1 /. Symbol[\"PolyLogTools`G\"][0, A_ /; A =!= 0, X_] :> -PolyLog[2, X/A]];\n",
        "Q1 = Coefficient[R1, ep, 0] === 1 && Coefficient[R1, ep, 1] === 0 && ",
        "TrueQ[Abs[N[(Coefficient[R1, ep, 2] - PolyLog[2, -1/3] - PolyLog[2, -1/5]) /. {u -> 1/3, v -> 1/5}, 30]] < 10^-20];\n",
        "Q2 = Map[Names[\"MBAnalytica`SymbolicSum`Private`\" <> #] === {} &, {\"S\", \"H\", \"L\", \"SinfToL\"}];\n",
        "R3 = MBEvaluate[Gamma[-z] Gamma[1 - z] Gamma[1 + z]^2, {ep, 0}, Method -> \"SymbolicSum\", Complex -> True];\n",
        "Print[StringJoin[\"W3RISC \", ToString[{Q1, Q2, R3}, InputForm]]];\nCloseKernels[];\n"], "Text"];
      Out = RunProcess[{Kernel1, "-noprompt", "-script", Script}];
      Quiet[DeleteDirectory[Dir, DeleteContents -> True]];
      StringContainsQ[Out["StandardOutput"], "W3RISC {True, {True, True, True, True}, 1/2}"]];
    Check1["Sigma loaded by the caller before the first SymbolicSum call", Run1[{"Sigma"}]];
    Check1["HarmonicSums, Sigma and EvaluateMultiSums loaded by the caller before the first SymbolicSum call",
      Run1[{"HarmonicSums", "Sigma", "EvaluateMultiSums"}]]]];

Print[""];
Failed1 = Select[TestResults, ! Last[#] &];
If[TestResults === {} || Failed1 =!= {},
  Print["Regression tests FAILED: ", If[TestResults === {}, "no test ran", StringRiffle[Keys[Failed1], ", "]]];
  Exit[1]];
Print["Regression tests passed: ", Length[TestResults], " tests"];
Exit[0];
