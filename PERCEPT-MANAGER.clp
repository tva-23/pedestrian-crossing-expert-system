; Fiecare tN.clp este un instantaneu complet, nu un delta.
(defrule PERCEPT-MANAGER::remove-old-percepts
  (declare (salience 100))
  (tic)
  ?p <- (ag_percept)
  =>
  (retract ?p))

(defrule PERCEPT-MANAGER::read-frame
  ?tick <- (tic (scenario ?s) (frame ?n))
  ?old <- (timp (valoare ?previous))
  (test (= ?n (+ ?previous 1)))
  =>
  (retract ?tick)
  (modify ?old (valoare ?n))
  (set-current-module PERCEPT-MANAGER)
  (bind ?loaded (load-facts (str-cat ?s "/t" ?n ".clp")))
  (assert (load-status (scenario ?s) (frame ?n) (result ?loaded))))

(defrule PERCEPT-MANAGER::publish-frame
  ?status <- (load-status (scenario ?s) (frame ?n) (result ~FALSE))
  =>
  (retract ?status)
  (assert (percepts-ready (scenario ?s) (frame ?n))))

(defrule PERCEPT-MANAGER::abort-on-read-error
  ?status <- (load-status (scenario ?s) (frame ?n) (result FALSE))
  =>
  (retract ?status)
  (printout t "ERROR," ?s "," ?n ",load-failed" crlf)
  (halt))
