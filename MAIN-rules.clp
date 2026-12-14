; MAIN coordoneaza ciclul: perceptie -> inferenta -> urmatorul cadru.
(defrule MAIN::request-frame
  ?c <- (cycle (next ?n) (phase ready))
  (test (<= ?n ?*frame-count*))
  =>
  (modify ?c (phase loading))
  (assert (tic (scenario ?*scenario*) (frame ?n)))
  (focus PERCEPT-MANAGER))

(defrule MAIN::dispatch-agent
  ?c <- (cycle (next ?n) (phase loading))
  (percepts-ready (scenario ?s) (frame ?n))
  =>
  (modify ?c (phase inferring))
  (focus AGENT))

(defrule MAIN::advance-frame
  ?c <- (cycle (next ?n) (phase inferring))
  ?done <- (agent-done (scenario ?s) (frame ?n))
  =>
  (retract ?done)
  (modify ?c (next (+ ?n 1)) (phase ready)))

(defrule MAIN::finish-scenario
  ?c <- (cycle (next ?n) (phase ready))
  (test (> ?n ?*frame-count*))
  =>
  (modify ?c (phase finished))
  (printout t "DONE," ?*scenario* "," (- ?n 1) crlf))
