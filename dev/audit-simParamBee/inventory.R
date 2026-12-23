# Generates call-review.txt from LOCAL source and overwrites that file.
# Run in a disposable copy to preserve the historical evidence bundle.
# Does not regenerate inventory.md or source-fingerprints.txt.
# Run from package root: Rscript dev/audit-simParamBee/inventory.R
root <- '.'
outdir <- 'dev/audit-simParamBee'
records <- list()
short <- function(x) paste(deparse(x, width.cutoff = 160), collapse = ' ')
for (file in sort(list.files(
  file.path(root, 'R'),
  pattern = '\\.R$',
  full.names = TRUE
))) {
  p <- parse(file, keep.source = TRUE)
  pd <- getParseData(p)
  fl <- sort(pd$line1[pd$token == 'FUNCTION'])
  idx <- 0L
  walk <- function(x, path = '') {
    if (!is.call(x) && !is.pairlist(x) && !is.expression(x)) {
      return()
    }
    if (is.call(x) && identical(x[[1]], as.name('function'))) {
      idx <<- idx + 1L
      records[[length(records) + 1L]] <<- list(
        name = path,
        file = basename(file),
        line = fl[idx],
        formals = x[[2]],
        body = x[[3]],
        expr = x
      )
    }
    if (is.call(x) && as.character(x[[1]])[1] %in% c('<-', '=')) {
      walk(x[[3]], short(x[[2]]))
      return()
    }
    n <- names(x)
    for (i in seq_along(x)) {
      if (is.symbol(x[[i]]) || is.null(x[[i]])) {
        next
      }
      label <- if (!is.null(n) && nzchar(n[i])) {
        paste0(path, '$', n[i])
      } else {
        paste0(path, '/', i)
      }
      walk(x[[i]], label)
    }
  }
  walk(p)
}
aliases <- c(
  isVirginQueen = 'isVirginQueens',
  areFathersPresent = 'isFathersPresent',
  areWorkersPresent = 'isWorkersPresent',
  areDronesPresent = 'isDronesPresent',
  isVirginQueenPresent = 'isVirginQueensPresent',
  areVirginQueensPresent = 'isVirginQueensPresent'
)
ns <- asNamespace('AlphaSimR')
lookup <- list()
for (n in ls(ns, all.names = TRUE)) {
  f <- get(n, ns)
  if (is.function(f)) lookup[[n]] <- formals(f)
}
for (r in records) {
  if (!grepl('[/ $]', r$name)) lookup[[r$name]] <- r$formals
}
for (a in names(aliases)) {
  lookup[[a]] <- lookup[[aliases[[a]]]]
}
calls <- function(x) {
  out <- list()
  visit <- function(z) {
    if (!is.call(z)) {
      return()
    }
    if (identical(z[[1]], as.name('function'))) {
      return()
    }
    out[[length(out) + 1L]] <<- z
    for (j in seq_along(z)[-1]) {
      if (!is.symbol(z[[j]])) visit(z[[j]])
    }
  }
  visit(x)
  out
}
sink(file.path(outdir, 'call-review.txt'))
cat(
  'Static evidence; MISSING is a candidate, not a verdict.\nFormal callback names can shadow package functions. See README.md and inventory.md for reviewed conclusions.\nAlphaSimR version:',
  as.character(packageVersion('AlphaSimR')),
  '\n'
)
for (i in seq_along(records)) {
  r <- records[[i]]
  cat('\n###', i, r$name, r$file, r$line, '\n')
  cat('FORMALS:', short(r$formals), '\n')
  relevant <- list()
  for (cl in calls(r$body)) {
    head <- short(cl[[1]])
    name <- sub('^AlphaSimR::', '', head)
    if (
      head %in%
        c('sapply', 'lapply', 'vapply', 'apply', 'future_lapply') &&
        'FUN' %in% names(cl) &&
        is.symbol(cl$FUN)
    ) {
      cb <- as.character(cl$FUN)
      fmcb <- lookup[[cb]]
      if ('simParamBee' %in% names(fmcb)) {
        valcb <- if ('simParamBee' %in% names(cl)) {
          short(cl$simParamBee)
        } else {
          'MISSING'
        }
        cat('CALLBACK', cb, ': simParamBee =', valcb, ' :: ', short(cl), '\n')
        relevant[[length(relevant) + 1L]] <- list(
          call = short(cl),
          target = 'simParamBee',
          value = valcb
        )
      }
    }
    fm <- lookup[[name]]
    if (!is.null(fm) && any(c('simParamBee', 'simParam') %in% names(fm))) {
      target <- intersect(c('simParamBee', 'simParam'), names(fm))[1]
      fn <- eval(call('function', fm, quote(NULL)))
      mc <- tryCatch(
        match.call(fn, cl, expand.dots = FALSE),
        error = function(e) NULL
      )
      val <- if (target %in% names(cl)) {
        short(cl[[target]])
      } else if (!is.null(mc) && target %in% names(mc)) {
        short(mc[[target]])
      } else {
        'MISSING'
      }
      cat('CALL', head, ':', target, '=', val, ' :: ', short(cl), '\n')
      relevant[[length(relevant) + 1L]] <- list(
        call = short(cl),
        target = target,
        value = val
      )
    }
  }
  records[[i]]$relevant <- relevant
  cat('BODY:', short(r$body), '\n')
}
sink()
cat('Functions:', length(records), '\n')
