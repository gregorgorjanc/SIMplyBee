# Individual and colony variance model

The fixed, non-inbred baseline is implemented in both mappings. General ancestry,
unequal contributions, random sizes, and sample-variance targets below are
proposed extensions. See the [plan](variance_ind_col_plan.md) for status and
[paper notes](variance_ind_col_paper_summaries.md) for source-specific assumptions.

## Quantities and baseline

Each diploid bee has queen-effect and worker-effect genetic values. Let their
base variances be `v_q,v_w` and covariance `c_qw`; environmental counterparts
are `e_q,e_w,cE_qw`. Require nonnegative variances and positive-semidefinite
covariance matrices. Genetic and environmental deviations are independent.
Environments of different bees are independent even when `cE_qw != 0`.

For queen q and worker weights a, colony components are
`Q=g_q(q)`, `W=sum(a_u*g_w(u))`, and `G_C=Q+W`. Use a=1 for sums and a=1/N
for means, N>0. The supported baseline assumes non-inbred, mutually unrelated
colony queens and DPQs, distinct fathers, and equal father counts per DPQ.
It excludes selection and genotype-dependent survival/counts.

| Pair within a colony | Additive relationship |
| --- | ---: |
| Same worker | 1 |
| Distinct workers, same father | 3/4 |
| Distinct fathers, same DPQ | 1/2 |
| Different DPQs | 1/4 |
| Queen and worker | 1/2 |

A worker's centred value is `g_w=0.5*g_w(queen)+h_f+m`. The maternal,
transmitted haploid paternal, and maternal-segregation variances are v_w/4,
v_w/2, and v_w/4. Same-father daughters share the first two terms, giving
3*v_w/4. SIMplyBee's stored doubled-haploid drone value is twice the transmitted
centred value: stored variance is 2*v_w, transmitted variance v_w/2. Match
intercepts/means to that convention when using actual genetic values.

## Finite workers and family allocation

For N>1, let p1,p2 describe a shared father and a shared DPQ for two distinct
workers. With unrelated parents, `r=(1+p1+p2)/4` and

```text
K_w(sum) = N + N*(N-1)*r       K_w(mean) = r + (1-r)/N
h(sum)   = N/2                h(mean)   = 1/2
K_e(sum) = N                  K_e(mean) = 1/N
Var(G_C) = v_q + K_w*v_w + 2*h*c_qw
Var(E_C) = e_q + K_e*e_w
```

For random independent father assignment with probabilities p_f, let
`t_j=sum(p_f for fathers from DPQ j)`. Then `p1=sum(p_f^2)` and `p2=sum(t_j^2)`.
The API uses equal p_f and equal fathers per DPQ: p1=1/F, p2=1/S.

For realised family counts n_f,n_j, use ordered distinct-worker counts:
`p1=sum(n_f*(n_f-1))/(N*(N-1))` and analogously for p2. Do not use prospective
probabilities for fixed realised counts. N=1 has only its diagonal contribution.
Exactly balanced workers require N divisible by F; both API modes require F
divisible by S. Stored fathers with no sampled workers are valid in random mode.

If F drone DPQ labels themselves are iid uniform over S available DPQs,
`E[p2|F,S]=1/F+(1-1/F)/S`, not 1/S. That is a different mating design from the
API's equal mate counts. Integrate reciprocal counts, not reciprocals of means.
For M2 in the simulation design, X=F-5 is Poisson(10) and
`E[p2|X]=(5+2.8*X+0.2*X^2)/(5+X)^2`; M3 uses positive Poisson(15) F.
Numerical expectations for M0–M3 are retained in the independent check output.

## General ancestry and sample variance (not implemented in the API)

Let A be the additive relationship matrix for diploid queens and workers,
relative to the base covariance G0, with `Cov(g_t(u),g_s(v))=A_uv*G0_ts`.
Conditional on ancestry, identities, and weights (not realised parental values):

```text
K_q = A_qq;  K_w = a' A_ww a;  h = A_qw a;  K_e = a' a
Var(Q) = K_q*v_q;  Var(W) = K_w*v_w;  Cov(Q,W) = h*c_qw
Var(G_C) = K_q*v_q + K_w*v_w + 2*h*c_qw
Var(E_C) = e_q + K_e*e_w
```

Inbreeding changes genetic diagonals and queen–worker relationships, not the
queen environmental multiplier. For example, a queen with f=0.5 and unrelated
mates has K_q=1.5 and queen–worker relationship 0.75; non-inbred offspring still
have diagonal 1. One average DPQ relationship cannot represent arbitrary ancestry.

For non-inbred DPQs with relationship matrix A_D and unrelated focal queens,
prospective `r=1/4+p1/4+(t' A_D t)/4`. Realised pairs need their realised weights.
For two colonies with distinct drones, shared-DPQ worker covariance is
`L_i*L_j*v_w*(t_i' A_D t_j)/4`, with L=N for sums and L=1 for means.

For general colony selection/aggregation matrices B_q,B_w:

```text
K_Q = B_q A B_q'; K_W = B_w A B_w'; K_QW = B_q A B_w'
Sigma_G = v_q*K_Q + v_w*K_W + c_qw*(K_QW + K_QW')
```

Distinct-bee independent environments give diagonal Sigma_E with entries
`e_q+K_ei*e_w`. Reused bees, shared environments, or repeated phenotypes need a
new environmental model. With m colonies, H=I-11'/m and mean vector mu,

```text
E[var(C)]    = (trace(H Sigma) + mu' H mu)/(m-1)
E[popVar(C)] = (trace(H Sigma) + mu' H mu)/m
```

Use the cross-covariance matrix and `mu_Q' H mu_W` for sample covariance.
Under exchangeability/equal means, sample variance expectation is marginal
variance minus between-colony covariance. Thus one apiary sharing five DPQs
is not an independent sample for checking marginal predictions.

## Random counts (not implemented in the API)

Use `Cov(C)=E[Cov(C|D)]+Cov(E[C|D])`. For N independent of a fixed prospective
r and genetic values, with base worker mean mu_w:

```text
Var(G_C,sum) = v_q + {E[N]+E[N*(N-1)]*r}*v_w
               + E[N]*c_qw + Var(N)*mu_w^2
Var(E_C,sum) = e_q + E[N]*e_w
Var(G_C,mean) = v_q + {r+(1-r)*E[1/N]}*v_w + c_qw
Var(E_C,mean) = e_q + E[1/N]*e_w
```

Means condition on N>0. For Poisson(100), E[N(N-1)]=10000 and
E[1/N|N>0]=0.010102062528; positive-count conditioning is negligible for E[N]
at this mean. Random mating requires E[N(N-1)r(D)], not a guessed average r
unless independence justifies factorisation. The mean-driven size contribution
is variance of mapped values, not automatically transmissible genetic variance.

## Inverse and current API contract

For known marginal coefficients, `v_q=V_Q/K_q`, `v_w=V_W/K_w`, `c_qw=C_QW/h`.
Require positive variance coefficients and nonzero h for a unique inverse.
If h=0, zero covariance leaves c_qw unidentified; nonzero covariance is incompatible.
If a paper reports twice covariance, divide by two first. The colony correlation
must satisfy `abs(cor)<=abs(h)/sqrt(K_q*K_w)` for a feasible individual inverse.
The implementation tolerates tiny floating-point overshoot before clamping.

Both functions return the same flat fields, including design settings. Select
`result[names(formals(destination))]` for `do.call()`. The forward retains the
supplied individual corE and computes its covariance. The inverse returns both
as NA; supply an explicit corE before mapping forward. Between-bee environmental
covariance is zero. Calculated correlations are NA at zero variance; the inverse
accepts NA correlations only when a corresponding variance is zero. Forward
individual correlations must still be finite. Inputs and counts are validated.

Sample-component inversion needs centred coefficients and removal of mean terms;
random-design inversion needs integrated coefficients. Neither is in the public
API. A total colony variance alone does not identify the separate components.

## Numerical reference

N=100,F=15,S=5, random workers, unit individual variances, c_qw=-0.5.
The sample predictions additionally assume independent focal queens, distinct
mates across colonies, and five shared unrelated DPQs with equal contributions.

| Quantity | Sum | Mean |
| --- | ---: | ---: |
| Marginal worker variance | 3235 | 0.3235 |
| Between-colony worker covariance | 500 | 0.05 |
| Expected sample worker variance | 2735 | 0.2735 |
| Queen–worker covariance | -25 | -0.25 |
| Marginal colony genetic variance | 3186 | 0.8235 |
| Expected sample colony genetic variance | 2686 | 0.7735 |
| Colony environmental variance | 101 | 1.01 |
| Expected sample phenotypic variance | 2787 | 1.7835 |

With realised 7,7,6 workers per father within each 20-worker DPQ family, the
worker-sum coefficient is 3192.5. Fractional 100/15 workers per father are not a
valid balanced design (the historical formula gave 3191.6667).
R1's specified ancestral sister-DPQ design has mean DPQ relationship 19/60;
its mean-worker marginal/between-colony coefficients are 0.3862/0.1133333.
These are finite-generation expectations, not a universal equilibrium value.

## Evidence and finite-genome calibration caveats

[Independent checks](variance_ind_col_validate_model.R) cover pair counts,
matrix aggregation, an inbred queen, inverse feasibility, random-count moments,
and sample centring. Their Gaussian transmissions do not validate finite-locus
SIMplyBee inheritance. Current package tests exercise both round trips; broader
independent API assertions remain on the plan.

Record nominal and realised founder covariance. An earlier AlphaSimR 2.0.0
probe (seed 4926, 105 founders, 2 chromosomes, 100 segregating sites, 50 QTL per
chromosome, unit variances and corA=-0.5) gave covariance -0.4393734 despite
unit founder variances. This is a recorded diagnostic, not a universal value.
Founder calibration, finite linked QTL, drift, and selection can affect agreement.

A QTL GRM needs explicit base allele frequencies and a justified separable
covariance model; an unweighted GRM need not reproduce fixed trait effects.
For actual effects, align QTL columns and compute `z_q=X_q*beta_q+mu_q`,
`z_w=X_w*beta_w+s*mu_w`, where X_w aggregates worker dosages and s sums weights.
Then `Z' H Z/d` is realised component covariance, d=m-1 or m. Use actual
intercepts and drone dosage conventions. This is a realised calculation, not
an expectation over new meioses.

Optional calibration remains proposed. For common individual features with
positive-definite covariance S=R_S'R_S and target T=R_T'R_T, transforming effects
by M=solve(R_S,R_T) yields M'SM=T on that reference. It can change pleiotropy;
rank deficiency and incompatible targets need explicit handling. Scaling two
colony component effects separately preserves correlation, while whitening
colony outputs need not correspond to feasible individual effects because the
queen/worker aggregation operators differ. Choose a target and supported effect
update method before fitting; freeze effects and validate fresh offspring and
later generations without recalibration.
