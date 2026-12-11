# MBAnalytica

`MBAnalytica` is a Mathematica package for the analytic evaluation of Mellin–Barnes (MB) integrals in terms of multiple polylogarithms, as Laurent expansions in a small parameter ε.

More details can be found in [arXiv:2612.10555](https://arxiv.org/abs/2612.10555).

## Dependencies

`MBAnalytica.wl` requires Mathematica 14 or later, and its methods use the following external tools:

- The method `SymbolicSum` of `MBAnalytica.wl` requires [HarmonicSums](https://risc.jku.at/sw/harmonicsums/), [Sigma](https://risc.jku.at/sw/sigma/) and [EvaluateMultiSums](https://risc.jku.at/sw/evaluatemultisums/)  
  J. Ablinger (HarmonicSums) and C. Schneider (Sigma and EvaluateMultiSums), see [RISC packages](#risc-packages) for the papers to be cited

- The methods `ExpandInt` and `Subtraction` use [GiNaC](https://www.ginac.de/) (the shell `ginsh`), [FLINT](https://flintlib.org/), GMP, MPFR, `cmake`, a C++ compiler and Python 3 with numpy, scipy and sympy  
  C. Bauer, A. Frink and R. Kreckel, [arXiv:cs/0004015](https://arxiv.org/abs/cs/0004015)

The following dependencies are automatically downloaded during installation as they are not distributed with this repository:

- [MB.m, MBresolve.m and barnesroutines.m](https://gitlab.com/feynmanintegrals/MB)  
  M. Czakon, [arXiv:hep-ph/0511200](https://arxiv.org/abs/hep-ph/0511200); A. V. Smirnov and V. A. Smirnov, [arXiv:0901.0386](https://arxiv.org/abs/0901.0386); D. A. Kosower

- [MBConicHulls.wl](https://github.com/SumitBanikGit/MBConicHulls)  
  B. Ananthanarayan, S. Banik, S. Friot and S. Ghosh, [arXiv:2012.15108](https://arxiv.org/abs/2012.15108)

- [PolyLogTools](https://gitlab.com/pltteam/plt)  
  C. Duhr and F. Dulat, [arXiv:1904.07279](https://arxiv.org/abs/1904.07279)

- [HPL](https://www.physik.uzh.ch/data/HPL/) and [HypExp](https://www.physik.uzh.ch/data/HypExp/)  
  D. Maître, [arXiv:hep-ph/0507152](https://arxiv.org/abs/hep-ph/0507152); T. Huber and D. Maître, [arXiv:hep-ph/0507094](https://arxiv.org/abs/hep-ph/0507094), [arXiv:0708.2443](https://arxiv.org/abs/0708.2443)

The repository includes `HyperIntica` and an extension of the integrator `HyperFLINT` of [SubTropica](https://github.com/SubTropica/SubTropica) (M. Giroux, S. Mizera and G. Salvatori, [arXiv:2604.20954](https://arxiv.org/abs/2604.20954)), both modified for `MBAnalytica`. The tables of HPL values at one of weight 7 to 10, which extend those of HPL, are generated from the [multiple zeta value data mine](https://www.nikhef.nl/~form/datamine/) (J. Blümlein, D. J. Broadhurst and J. A. M. Vermaseren, [arXiv:0907.2557](https://arxiv.org/abs/0907.2557)). The changes applied to the downloaded HPL and PolyLogTools are described in `dep/THIRD_PARTY_NOTICES.md`.

## Installation

1. Clone this repository.

```bash
git clone https://github.com/MBAnalytica/MBAnalytica.git
cd MBAnalytica
```

2. Install the system packages that `MBAnalytica` needs (a C++ compiler, `cmake`, GMP, MPFR, FLINT, GiNaC and Python 3) by running the command below, which checks them and installs the missing ones after you answer `y`. It uses the first `cmake` that runs (on Linux the first one on your `PATH`, on macOS the one of Homebrew), and `make deps CMAKE=/path/to/cmake` chooses another one.

```bash
make deps
```

3. Download [HarmonicSums](https://risc.jku.at/sw/harmonicsums/), [Sigma](https://risc.jku.at/sw/sigma/) and [EvaluateMultiSums](https://risc.jku.at/sw/evaluatemultisums/) directly from RISC, following the instructions on their web pages, and put them in one folder. These packages are required by the `SymbolicSum` method and are not distributed with `MBAnalytica`. Then build and install the package with the full path to this folder.

```bash
make install RISC=/path/to/RISC
```

The above command also downloads [MB.m, MBresolve.m and barnesroutines.m](https://gitlab.com/feynmanintegrals/MB), [MBConicHulls.wl](https://github.com/SumitBanikGit/MBConicHulls), [PolyLogTools](https://gitlab.com/pltteam/plt), [HPL](https://www.physik.uzh.ch/data/HPL/) and [HypExp](https://www.physik.uzh.ch/data/HypExp/), so these do not have to be downloaded separately. Finally, it adds the package to the `$Path` of Mathematica, so that `<< MBAnalytica.wl` loads it in every session.

4. Optionally, test the installation, which loads the package with `<< MBAnalytica.wl` and evaluates two examples with each method in a few minutes.

```bash
make test
```

The regression tests, which check exact results and controlled refusals of the package in a few minutes, are run with `make regression`.


## RISC packages

The method `SymbolicSum` uses the three encoded Mathematica packages HarmonicSums, Sigma and EvaluateMultiSums of the Computer Algebra and Applications group of the Research Institute for Symbolic Computation (RISC), Johannes Kepler University Linz. They are not part of `MBAnalytica` and are not distributed with it. Users need to obtain them directly from the RISC website, following the instructions on the pages linked below, and `make install RISC=/path/to/RISC` only records the folder of this installation. The GNU General Public License v3 applies to the code of `MBAnalytica` only, and the RISC packages keep their own license terms, given on their pages.

When `SymbolicSum` is used, please cite the following papers as well.

### HarmonicSums

[HarmonicSums](https://risc.jku.at/sw/harmonicsums/), developed by J. Ablinger, deals with nested sums and iterated integrals, such as harmonic sums and harmonic polylogarithms.

1. J. Ablinger, *A Computer Algebra Toolbox for Harmonic Sums Related to Particle Physics*, Diploma thesis, Johannes Kepler University Linz (2009), [arXiv:1011.1176](https://arxiv.org/abs/1011.1176).
2. J. Ablinger, *Computer Algebra Algorithms for Special Functions in Particle Physics*, PhD thesis, Johannes Kepler University Linz (2012), [arXiv:1305.0687](https://arxiv.org/abs/1305.0687).
3. J. Ablinger, *Computing the Inverse Mellin Transform of Holonomic Sequences using Kovacic's Algorithm*, [PoS RADCOR2017 (2018) 001](https://doi.org/10.22323/1.290.0001), [arXiv:1801.01039](https://arxiv.org/abs/1801.01039).
4. J. Ablinger, *Inverse Mellin Transform of Holonomic Sequences*, [PoS LL2016 (2016) 067](https://doi.org/10.22323/1.260.0067), [arXiv:1606.02845](https://arxiv.org/abs/1606.02845).
5. J. Ablinger, *The package HarmonicSums: Computer Algebra and Analytic aspects of Nested Sums*, [PoS LL2014 (2014) 019](https://doi.org/10.22323/1.211.0019), [arXiv:1407.6180](https://arxiv.org/abs/1407.6180).
6. J. Ablinger, J. Blümlein and C. Schneider, *Generalized Harmonic, Cyclotomic, and Binomial Sums, their Polylogarithms and Special Numbers*, [J. Phys. Conf. Ser. 523 (2014) 012060](https://doi.org/10.1088/1742-6596/523/1/012060), [arXiv:1310.5645](https://arxiv.org/abs/1310.5645).
7. J. Ablinger, *Discovering and Proving Infinite Binomial Sums Identities*, [Exp. Math. 26 (2017) 62](https://doi.org/10.1080/10586458.2015.1116028), [arXiv:1507.01703](https://arxiv.org/abs/1507.01703).
8. J. Ablinger, *An Improved Method to Compute the Inverse Mellin Transform of Holonomic Sequences*, [PoS LL2018 (2018) 063](https://doi.org/10.22323/1.303.0063).
9. J. Ablinger, *Discovering and Proving Infinite Pochhammer Sum Identities*, [Exp. Math. 31 (2022) 309](https://doi.org/10.1080/10586458.2019.1627254), [arXiv:1902.11001](https://arxiv.org/abs/1902.11001).
10. J. Ablinger, J. Blümlein and C. Schneider, *Analytic and Algorithmic Aspects of Generalized Harmonic Sums and Polylogarithms*, [J. Math. Phys. 54 (2013) 082301](https://doi.org/10.1063/1.4811117), [arXiv:1302.0378](https://arxiv.org/abs/1302.0378).
11. J. Ablinger, J. Blümlein, C. G. Raab and C. Schneider, *Iterated Binomial Sums and their Associated Iterated Integrals*, [J. Math. Phys. 55 (2014) 112301](https://doi.org/10.1063/1.4900836), [arXiv:1407.1822](https://arxiv.org/abs/1407.1822).
12. J. Ablinger, J. Blümlein and C. Schneider, *Harmonic Sums and Polylogarithms Generated by Cyclotomic Polynomials*, [J. Math. Phys. 52 (2011) 102301](https://doi.org/10.1063/1.3629472), [arXiv:1105.6063](https://arxiv.org/abs/1105.6063).
13. J. Blümlein and S. Kurth, *Harmonic sums and Mellin transforms up to two loop order*, [Phys. Rev. D 60 (1999) 014018](https://doi.org/10.1103/PhysRevD.60.014018), [arXiv:hep-ph/9810241](https://arxiv.org/abs/hep-ph/9810241).
14. J. Blümlein, *Algebraic relations between harmonic sums and associated quantities*, [Comput. Phys. Commun. 159 (2004) 19](https://doi.org/10.1016/j.cpc.2003.12.004), [arXiv:hep-ph/0311046](https://arxiv.org/abs/hep-ph/0311046).
15. J. Blümlein, *Structural Relations of Harmonic Sums and Mellin Transforms up to Weight w = 5*, [Comput. Phys. Commun. 180 (2009) 2218](https://doi.org/10.1016/j.cpc.2009.07.004), [arXiv:0901.3106](https://arxiv.org/abs/0901.3106).
16. E. Remiddi and J. A. M. Vermaseren, *Harmonic polylogarithms*, [Int. J. Mod. Phys. A 15 (2000) 725](https://doi.org/10.1142/S0217751X00000367), [arXiv:hep-ph/9905237](https://arxiv.org/abs/hep-ph/9905237).
17. J. A. M. Vermaseren, *Harmonic sums, Mellin transforms and integrals*, [Int. J. Mod. Phys. A 14 (1999) 2037](https://doi.org/10.1142/S0217751X99001032), [arXiv:hep-ph/9806280](https://arxiv.org/abs/hep-ph/9806280).

### Sigma

[Sigma](https://risc.jku.at/sw/sigma/), developed by C. Schneider, simplifies multiple sums by telescoping, creative telescoping and recurrence solving.

1. C. Schneider, *Symbolic Summation Assists Combinatorics*, [Sém. Lothar. Combin. 56 (2006) B56b](https://www.mat.univie.ac.at/~slc/wpapers/s56schneider.html).
2. C. Schneider, *Term Algebras, Canonical Representations and Difference Ring Theory for Symbolic Summation*, in *Anti-Differentiation and the Calculation of Feynman Amplitudes*, J. Blümlein and C. Schneider (eds.), Texts and Monographs in Symbolic Computation, [Springer (2021) 423](https://doi.org/10.1007/978-3-030-80219-6_17), [arXiv:2102.01471](https://arxiv.org/abs/2102.01471).

### EvaluateMultiSums

[EvaluateMultiSums](https://risc.jku.at/sw/evaluatemultisums/), developed by C. Schneider, evaluates multiple sums in terms of indefinite nested sums, building on Sigma and HarmonicSums.

1. C. Schneider, *Simplifying Multiple Sums in Difference Fields*, in *Computer Algebra in Quantum Field Theory: Integration, Summation and Special Functions*, C. Schneider and J. Blümlein (eds.), Texts and Monographs in Symbolic Computation, [Springer (2013) 325](https://doi.org/10.1007/978-3-7091-1616-6_14), [arXiv:1304.4134](https://arxiv.org/abs/1304.4134).
2. C. Schneider, *Modern Summation Methods for Loop Integrals in Quantum Field Theory: The Packages Sigma, EvaluateMultiSums and SumProduction*, [J. Phys. Conf. Ser. 523 (2014) 012037](https://doi.org/10.1088/1742-6596/523/1/012037), [arXiv:1310.0160](https://arxiv.org/abs/1310.0160).

## Files

| File | Description |
|------|-------------|
| `MBAnalytica.wl` | Main package file |
| `src/` | The three methods, the top-level command `MBEvaluate` and the command `CosmoTreeMB` |
| `dep/` | Bundled packages, and the folders into which the downloaded packages and tables are installed |
| `tests/` | Installation and regression tests, and benchmark integrals |
| `Examples.nb` | Example evaluations |
| `Makefile` | Installation |

## Authors

- Taushif Ahmed (University of Regensburg) — [taushif.ahmed@ur.de](mailto:taushif.ahmed@ur.de)
- Sumit Banik (SLAC National Accelerator Laboratory, Stanford University) — [banik@stanford.edu](mailto:banik@stanford.edu)
- Syed Mehedi Hasan (University of Regensburg) — [syed-mehedi.hasan@ur.de](mailto:syed-mehedi.hasan@ur.de)
- Andreas Rapakoulias (University of Regensburg) — [andreas.rapakoulias@ur.de](mailto:andreas.rapakoulias@ur.de)

`MBAnalytica` is distributed under the GNU General Public License v3.
