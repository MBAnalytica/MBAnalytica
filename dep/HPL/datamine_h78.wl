(* datamine_h78.wl: builds the HPLatOne tables of weight 7 and 8, h7table.mat and h8table.mat, from the multiple zeta
   value data mine (J. Bluemlein, D. J. Broadhurst and J. A. M. Vermaseren, arXiv:0907.2557).

   wolframscript -file datamine_h78.wl DATAMINE HPL OUT
     DATAMINE  folder with altlow.h, alt7.prc and alt8.prc of
               https://www.nikhef.nl/~form/datamine/alternating/rational/alldepth/ (alt7.prc.bz2 and alt8.prc.bz2 unpacked)
     HPL       folder with h6table.mat of HPL 2.0 (dep/HPL after make install)
     OUT       folder in which h7table.mat and h8table.mat are written

   The data mine gives H(w;1) for the finite words w, whose first letter is not 1 and whose last letter is not 0, in its
   basis. The trailing zeros of the other words are removed with the shuffle relation and H(0;1) = 0, and their leading
   ones with the stuffle relation of the Z-sums, in which Sinf = H(1;1) is kept, as in the h6table of HPL. The basis of
   the data mine is then written in the constants of HPL: Log[2], Zeta[n], PolyLog[n,1/2] = H(-1,1,...,1;1) and HPLs6,
   ..., HPLs8d, the S-sums at infinity of nmzv.m. The script checks that this reproduces the h6table for all 1089 words
   of weight 2 to 6 before it writes the two tables. *)

{dmDir, hplDir, outDir} = Take[Rest[$ScriptCommandLine], 3];
say[x__] := WriteString["stdout", StringJoin[ToString /@ {x}], "\n"];

(* the tables of the data mine, read as text: only rational numbers, + - * / ^ and the names of its constants are
   accepted, so that nothing in the files is evaluated as code *)
allowed = {"Sinf", "ln2", "z2", "e3", "e5", "e7", "h31", "h311", "h51", "h3111", "h511", "h331", "h31111", "h71", "h53",
   "h5111", "h3311", "h311111"};
readDM[file_] := Module[{text},
  text = StringReplace[ReadString[file], RegularExpression["\n\t+"] -> ""];
  Do[With[{m = StringCases[l, RegularExpression["^Fill alt(\\d+)\\(([-01,]+)\\) ?= ?([0-9A-Za-z+*/^ -]+);$"] -> {"$2", "$3"}]},
     If[m === {}, say["unexpected line in ", file, ": ", StringTake[l, UpTo[60]]]; Exit[1]];
     If[! SubsetQ[allowed, StringCases[m[[1, 2]], RegularExpression["[A-Za-z][A-Za-z0-9]*"]]],
       say["unexpected name in ", file, ": ", StringTake[l, UpTo[60]]]; Exit[1]];
     dm[ToExpression["{" <> m[[1, 1]] <> "}"]] = ToExpression[
       StringReplace[m[[1, 2]], RegularExpression["([A-Za-z][A-Za-z0-9]*)"] -> "dmsym[\"$1\"]"]]],
   {l, Select[StringSplit[text, "\n"], StringStartsQ["Fill"]]}]];
readDM[FileNameJoin[{dmDir, #}]] & /@ {"altlow.h", "alt7.prc", "alt8.prc"};
Get[FileNameJoin[{hplDir, "h6table.mat"}]];
canon[e_] := Expand[e /. {Zeta[2] -> Pi^2/6, Zeta[4] -> Pi^4/90, Zeta[6] -> Pi^6/945, Zeta[8] -> Pi^8/9450}];

(* a-words (letters -1, 0, 1), m-words, the keys of the HPL tables (m-words followed by the trailing zeros) and the
   Z-sums at infinity: H(m;1) = (-1)^#neg(m) Z_a with a_i = sigma_i sigma_(i-1) |m_i| and sigma_i = Sign[m_i] *)
toM[a_List] := Module[{m = {}, z = 0}, Do[If[x == 0, z++, AppendTo[m, x (z + 1)]; z = 0], {x, a}]; m];
toA[m_List] := Flatten[Table[Append[ConstantArray[0, Abs[x] - 1], Sign[x]], {x, m}]];
toKey[w_List] := With[{k = LengthWhile[Reverse[w], # === 0 &]}, Join[toM[Drop[w, -k]], ConstantArray[0, k]]];
hToZ[m_List] := With[{s = Sign[m]}, {(-1)^Count[m, _?Negative], s Prepend[Most[s], 1] Abs[m]}];
zToH[a_List] := With[{s = FoldList[Times, Sign[a]]}, {(-1)^Count[s, -1], s Abs[a]}];

(* Z-sums at infinity: the finite ones from the data mine, the leading ones removed with the stuffle product by Z_1 *)
zval[{}] = 1;
zval[a_List] := zval[a] = If[First[a] =!= 1,
   Module[{sg, m}, {sg, m} = zToH[a]; sg dm[toA[m]]],
   Module[{k = LengthWhile[a, # === 1 &], b = Rest[a], terms},
     terms = Join[Table[Join[Take[b, r], {1}, Drop[b, r]], {r, k, Length[b]}],
       Table[ReplacePart[b, r -> Sign[b[[r]]] (Abs[b[[r]]] + 1)], {r, 1, Length[b]}]];
     Expand[(dmsym["Sinf"] zval[b] - Total[zval /@ terms])/k]]];

(* H(w;1) of an a-word, the trailing zeros removed with the shuffle product by H(0;1) = 0 *)
hval[w_List] := hval[w] = Which[
   w === {}, 1,
   Last[w] === 0,
     Module[{k = LengthWhile[Reverse[w], # === 0 &], u},
       u = Drop[w, -k];
       If[u === {}, 0, Expand[-Total[Table[hval[Join[Take[u, i], {0}, Drop[u, i], ConstantArray[0, k - 1]]],
         {i, 0, Length[u] - 1}]]/k]]],
   First[w] =!= 1, dm[w],
   True, Module[{sg, a}, {sg, a} = hToZ[toM[w]]; Expand[sg zval[a]]]];

(* S-sums at infinity as sums of Z-sums *)
sval[s_List] := Expand[Total[Table[Module[{blocks = {}, cur = {First[s]}},
      Do[If[cuts[[i]] == 1, AppendTo[cur, s[[i + 1]]], AppendTo[blocks, cur]; cur = {s[[i + 1]]}], {i, Length[s] - 1}];
      zval[((Times @@ Sign[#]) Total[Abs[#]]) & /@ Append[blocks, cur]]],
    {cuts, Tuples[{0, 1}, Length[s] - 1]}]]];

(* the basis of the data mine in the constants of HPL: weights 1 to 6 from the h6table, weight 7 from
   Li7(1/2), HPLs7a = S(-5,1,1) and HPLs7b = S(5,-1,-1), weight 8 from Li8(1/2), HPLs8a = S(5,3), HPLs8b = S(-7,-1),
   HPLs8c = S(-5,-1,-1,-1) and HPLs8d = S(-5,-1,1,1) *)
dict = {dmsym["ln2"] -> Log[2], dmsym["z2"] -> Pi^2/6, dmsym["e3"] -> 3/4 Zeta[3], dmsym["e5"] -> 15/16 Zeta[5],
   dmsym["e7"] -> 63/64 Zeta[7], dmsym["Sinf"] -> Sinf,
   dmsym["h31"] -> canon[HPLatOne[{-3, -1}]], dmsym["h311"] -> canon[HPLatOne[{-3, -1, -1}]],
   dmsym["h51"] -> canon[HPLatOne[{-5, -1}]], dmsym["h3111"] -> canon[HPLatOne[{-3, -1, -1, -1}]]};
low = Flatten[Table[Tuples[{-1, 0, 1}, n], {n, 2, 6}], 1];
nlow = Count[low, w_ /; canon[hval[w] /. dict] - canon[HPLatOne[toKey[w]]] === 0];
say["weights 2 to 6: ", nlow, " of ", Length[low], " words agree with the h6table of HPL"];
If[nlow =!= Length[low], Exit[1]];
dict = Join[dict, MapAt[canon, First@Solve[{
      PolyLog[7, 1/2] == canon[hval[{-1, 1, 1, 1, 1, 1, 1}] /. dict],
      HPLs7a == canon[sval[{-5, 1, 1}] /. dict], HPLs7b == canon[sval[{5, -1, -1}] /. dict]},
     dmsym /@ {"h511", "h331", "h31111"}], {All, 2}]];
dict = Join[dict, MapAt[canon, First@Solve[{
      PolyLog[8, 1/2] == canon[hval[{-1, 1, 1, 1, 1, 1, 1, 1}] /. dict],
      HPLs8a == canon[sval[{5, 3}] /. dict], HPLs8b == canon[sval[{-7, -1}] /. dict],
      HPLs8c == canon[sval[{-5, -1, -1, -1}] /. dict], HPLs8d == canon[sval[{-5, -1, 1, 1}] /. dict]},
     dmsym /@ {"h71", "h53", "h5111", "h3311", "h311111"}], {All, 2}]];

(* the two tables *)
Do[Module[{out = OpenWrite[FileNameJoin[{outDir, "h" <> ToString[n] <> "table.mat"}], PageWidth -> Infinity]},
   WriteString[out, "(* weight-" <> ToString[n] <> " HPLatOne table, generated " <> DateString[{"Year", "-", "Month", "-", "Day"}] <>
     " by datamine_h78.wl from the MZV data mine (J. Bluemlein, D. J. Broadhurst, J. A. M. Vermaseren, arXiv:0907.2557; " <>
     "altlow.h, alt7.prc" <> If[n == 8, ", alt8.prc", ""] <> "): finite words from the data mine, trailing zeros by the " <>
     "shuffle relation with H(0;1)=0, leading ones by the stuffle relation of the Z-sums with Sinf=H(1;1); stuffle/Sinf " <>
     "convention; validated against shipped h6table 1089/1089. Constants HPLs6..HPLs8d native to HPL.m/nmzv.m. *)\n"];
   Do[WriteString[out, "HPLatOne/:HPLatOne[{" <> StringRiffle[ToString /@ toKey[w], ","] <> "}]:=" <>
       StringDelete[ToString[canon[hval[w] /. dict], InputForm, PageWidth -> Infinity], " "] <> ";\n"],
     {w, Tuples[{-1, 0, 1}, n]}];
   Close[out];
   say["weight ", n, ": ", 3^n, " words written"]],
  {n, 7, 8}];
Exit[0];
