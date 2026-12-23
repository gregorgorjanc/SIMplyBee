# Independent algebra and Gaussian-moment checks; not a test of the current API.
checks <- 0L
check <- function(label, actual, expected, tol = 1e-10) {
  stopifnot(isTRUE(all.equal(actual, expected, tolerance = tol, check.attributes = FALSE)))
  checks <<- checks + 1L
  cat(sprintf("PASS %02d %s\n", checks, label))
}
n <- 100; nf <- 15; ns <- 5
r <- 1/4 + 1/(4*nf) + 1/(4*ns)
b <- 1/(4*ns)
k <- n + n*(n-1)*r
check("distinct-worker relationship", r, 19/60)
check("finite worker-sum multiplier", k, 3235)
check("finite worker-mean multiplier", k/n^2, .3235)
check("shared-DPQ between-colony multiplier (mean)", b, .05)
check("sample worker-sum multiplier", k-n^2*b, 2735)
check("sample worker-mean multiplier", k/n^2-b, .2735)
# Five groups of exactly 20 workers; 7,7,6 workers per drone within each DPQ.
fams <- rep(c(7,7,6), ns)
ss <- sum(fams*(fams-1)); dp <- sum(rep(20, ns)*19)
kw <- n + .75*ss + .5*(dp-ss) + .25*(n*(n-1)-dp)
check("realised balanced-worker diagnostic", kw, 3192.5)
check("unattainable fractional balanced families", n + .75*(n^2/nf-n) + .5*(n^2/ns-n^2/nf) + .25*(n^2-n^2/ns), 9575/3)
# Random assignment of fixed F fathers to S DPQs has a finite-F correction.
check("multinomial DPQ contribution p2", 1/nf + (1-1/nf)/ns, .2533333333333333)
check("p2 exceeds balanced DPQ contribution", (1/nf+(1-1/nf)/ns)-1/ns, (1-1/ns)/nf)
# General covariance reconstructed from independent latent variables.
# Three unrelated queens, two shared DPQs, two unique mates per queen, four workers.
m <- 3; nw <- 4; fd <- rep(c(1,1,2,2),m)
q <- rep(seq_len(m),each=nw); dpq <- fd
nbees <- m+m*nw
L <- matrix(0,nbees,m+2+m*2+m*nw)
L[cbind(seq_len(m),seq_len(m))] <- 1
for(w in seq_len(m*nw)) {
  row <- m+w
  L[row,q[w]] <- .5
  L[row,m+dpq[w]] <- .5
  L[row,m+2+(q[w]-1)*2+fd[w]] <- .5
  L[row,m+2+m*2+w] <- .5
}
A <- tcrossprod(L)
check("worker diagonal from four transmissions", diag(A)[m+seq_len(m*nw)],rep(1,m*nw))
check("same father relationship",A[m+1,m+2],.75)
check("different DPQ, common mother relationship",A[m+1,m+3],.25)
Lfull <- L; Lfull[m+3,m+2] <- 0; Lfull[m+3,m+1] <- .5
Afull <- tcrossprod(Lfull)
check("different fathers from the same DPQ",Afull[m+1,m+3],.5)
check("different colonies, common DPQ relationship",A[m+1,m+nw+1],.25)
Q <- matrix(0,m,nbees);Q[cbind(seq_len(m),seq_len(m))]<-1
W <- matrix(0,m,nbees)
for(i in seq_len(m)) W[i,m+(i-1)*nw+seq_len(nw)] <- 1/nw
Kq <- Q%*%A%*%t(Q);Kw <- W%*%A%*%t(W);Hqw <- Q%*%A%*%t(W)
check("general queen-worker covariance multiplier",diag(Hqw),rep(.5,m))
check("general worker variance from pair counts",diag(Kw),rep(.5625,m))
check("general between-colony covariance",Kw[1,2],.125)
cqw <- -.5
Sigma <- Kq+Kw+cqw*(Hqw+t(Hqw))
G <- matrix(c(1,cqw,cqw,1),2)
B <- cbind(Q,W)
check("matrix formula versus joint two-trait covariance",Sigma,B%*%kronecker(G,A)%*%t(B))
for(cenv in c(-.9,0,.9)) {
  E0 <- matrix(c(1,cenv,cenv,1),2)
  SigmaE <- B%*%kronecker(E0,diag(nbees))%*%t(B)
  check(paste("independent-bee environmental variance at corE",cenv),SigmaE,diag(1+1/nw,m))
}
H <- diag(m)-matrix(1/m,m,m)
check("centred sample variance",sum(diag(H%*%Sigma))/(m-1),1+.5625-.125-.5)
mu <- c(0,1,2)
check("unequal means add sample variance",drop(t(mu)%*%H%*%mu)/(m-1),var(mu))
# Conditional pedigree with inbreeding/relationships: same matrix algebra applies.
L2 <- L; L2[,1] <- sqrt(1.5)*L2[,1]
# Queen 1 has F=.5; her independent maternal segregation variance is (1-F)/4.
for(w in seq_len(nw)) L2[m+w,m+2+m*2+w] <- sqrt(.125)
A2 <- tcrossprod(L2)
check("inbred queen diagonal",A2[1,1],1.5)
check("offspring of inbred queen and unrelated fathers remain non-inbred",diag(A2)[m+seq_len(nw)],rep(1,nw))
check("inbred queen-worker covariance multiplier",drop(Q[1,,drop=FALSE]%*%A2%*%W[1,]),.75)
# Inverse feasibility is stricter than just |colony correlation| <= 1.
kq <- 1;kw <- .3235;h <- .5;vq <- 2;vw <- 3;c <- -.8
obs <- c(vq*kq,vw*kw,c*h)
check("component inverse",c(obs[1]/kq,obs[2]/kw,obs[3]/h),c(vq,vw,c))
check("maximum feasible colony correlation",h/sqrt(kq*kw),sqrt(2500/3235))
stopifnot(.95*sqrt(kq*kw)/h > 1)
check("one-worker variance coefficient",1+1*(1-1)*r,1)
check("large-group mean limit",r+(1-r)/1e10,r,tol=1e-9)
# Random N: factorial moment and reciprocal moment; N is independent of mating.
lambda <- 100
check("Poisson worker-sum multiplier",lambda+lambda^2*r,9800/3)
check("extra random-size genetic variance",lambda+lambda^2*r-k,lambda*r)
np <- seq_len(300); pn <- dpois(np,lambda)/(-expm1(-lambda)); recip <- sum(pn/np)
check("mean coefficient via total variance",sum(pn*(r+(1-r)/np)),r+(1-r)*recip)
stopifnot(recip > 1/lambda)
check("nonzero worker mean contributes random-size variance",sum(pn*(2*np-2*lambda)^2),4*lambda)
cat(sprintf("E[1/N | N>0] at Poisson(100): %.12f\n",recip))
# Related-DPQ baseline: independent focal queens, sister DPQ mean relationship.
s <- 19/60
r1 <- r+(1-1/ns)*s/4;b1 <- b+(1-1/ns)*s/4
check("related-DPQ within-worker relationship",r1,.38)
check("related-DPQ marginal worker-mean coefficient",r1+(1-r1)/n,.3862)
check("related-DPQ between-colony coefficient",b1,17/150)
check("related-DPQ sample worker-mean coefficient",r1+(1-r1)/n-b1,4093/15000)
# Integrate exact inverse-count moments for the four mating designs.
x <- 0:150; px <- dpois(x,10)
e1_m2 <- sum(px/(5+x))
e2_m2 <- sum(px*(5+2.8*x+.2*x^2)/(5+x)^2)
f <- 1:200; pf <- dpois(f,15)/(-expm1(-15))
e1_m3 <- sum(pf/f)
mating <- data.frame(mating=c("M0","M1","M2","M3"),
  E_invF=c(1/15,mean(1/(3*(1:5))),e1_m2,e1_m3),
  E_p2=c(.2,mean(1/(1:5)),e2_m2,.2+.8*e1_m3))
mating$r_R0 <- .25+.25*mating$E_invF+.25*mating$E_p2
mating$r_R1 <- mating$r_R0+.25*(1-mating$E_p2)*19/60
check("M1 average relationship from inverse counts",mating$r_R0[2],181/450)
check("M2 conditional second moments at zero excess drones",(5+2.8*0+.2*0^2)/(5+0)^2,1/5)
check("M3 probabilities sum after positive-count conditioning",sum(pf),1)
check("M1 matched-mean companion is a different design",.25+.25/9+.25/3,13/36)
print(mating,digits=10,row.names=FALSE)
cat(sprintf("\n%d deterministic checks passed.\n",checks))
# Independent latent-normal construction with exact multinomial father counts.
# This validates the moment model, not finite-locus SIMplyBee inheritance.
set.seed(20260929)
nrep <- 2000L; ncol <- 100L
rows <- list()
for(related in c(FALSE,TRUE)) for(random_n in c(FALSE,TRUE)) {
  ss <- if(related) 19/60 else 0
  rr <- r+.2*ss;bb <- b+.2*ss
  results <- matrix(NA_real_,nrep,4)
  for(rep in seq_len(nrep)) {
    nn <- if(random_n) rpois(ncol,100) else rep(100,ncol)
    stopifnot(all(nn>0))
    counts <- if(random_n) vapply(nn,function(ni) rmultinom(1,ni,rep(1/15,15))[,1],integer(15)) else rmultinom(ncol,100,rep(1/15,15))
    qw <- rnorm(ncol);qq <- -.5*qw+sqrt(.75)*rnorm(ncol)
    dpq_value <- sqrt(ss)*rnorm(1)+sqrt(1-ss)*rnorm(5)
    fathers <- matrix(.5*rep(dpq_value,each=3),15,ncol)+matrix(rnorm(15*ncol,sd=.5),15,ncol)
    worker_sum <- .5*nn*qw+colSums(counts*fathers)+sqrt(nn)*rnorm(ncol,sd=.5)
    cs <- qq+worker_sum;cm <- qq+worker_sum/nn
    results[rep,] <- c(var(cs),var(cm),mean(cs^2),mean(cm^2))
  }
  kwsum <- if(random_n) lambda+lambda^2*rr else n+n*(n-1)*rr
  kwmean <- if(random_n) rr+(1-rr)*recip else rr+(1-rr)/n
  expected <- c(1+kwsum-50-10000*bb,1+kwmean-.5-bb,1+kwsum-50,1+kwmean-.5)
  avg <- colMeans(results);se <- apply(results,2,sd)/sqrt(nrep)
  rows[[length(rows)+1L]] <- data.frame(related_DPQ=related,poisson_workers=random_n,
    quantity=c("sample_sum","sample_mean","marginal_sum","marginal_mean"),expected=expected,observed=avg,MCSE=se,z=(avg-expected)/se)
}
res <- do.call(rbind,rows);print(res,digits=7,row.names=FALSE)
crit <- qt(1-.01/(2*nrow(res)),df=nrep-1)
stopifnot(all(abs(res$z)<crit))
cat(sprintf("\nAll %d Gaussian moment checks passed (family-wise 1%% threshold |z| < %.3f).\n",nrow(res),crit))
