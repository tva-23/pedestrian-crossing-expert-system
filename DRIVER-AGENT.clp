; DRIVER-AGENT: perceptii -> convingeri momentane -> situatie -> decizie.
; Reguli originale pentru trecerea de pietoni. Nu se folosesc IF in RHS.
; Timpul include housekeeping, copierea perceptiilor si inferenta, nu I/O de fisier.

(deffunction AGENT::stop-distance (?speed)
  (bind ?v (/ ?speed 3.6))
  (return (+ ?v (/ (* ?v ?v) 6.0) 2.0)))

(deffunction AGENT::approach-distance (?speed)
  (return (max 35.0 (stop-distance ?speed))))

(defrule AGENT::begin-timed
  (declare (salience 100))
  (percepts-ready (frame ?n))
  (timp (valoare ?n))
  (not (stage))
  (test (eq ?*ag-measure-time* TRUE))
  =>
  (assert (cycle-clock (started (time))))
  (assert (stage (phase init))))

(defrule AGENT::begin-untimed
  (declare (salience 100))
  (percepts-ready (frame ?n))
  (timp (valoare ?n))
  (not (stage))
  (test (neq ?*ag-measure-time* TRUE))
  =>
  (assert (stage (phase init))))

(defrule AGENT::remove-old-beliefs
  (declare (salience 90))
  (stage (phase init))
  ?b <- (ag_bel (bel_type moment))
  => (retract ?b))

(defrule AGENT::start-copy
  (declare (salience 80))
  ?s <- (stage (phase init))
  => (modify ?s (phase copy)))

(defrule AGENT::percept-to-belief
  (declare (salience 70))
  (stage (phase copy))
  (ag_percept (percept_pobj ?o) (percept_pname ?p) (percept_pval ?v))
  =>
  (assert (ag_bel (bel_type moment) (bel_pobj ?o) (bel_pname ?p) (bel_pval ?v))))

(defrule AGENT::start-inference
  (declare (salience 60))
  ?s <- (stage (phase copy))
  => (modify ?s (phase infer)))

; Detecteaza valori contradictorii pentru proprietati cu o singura valoare.
(defrule AGENT::contradictory-perception
  (declare (salience 55))
  (stage (phase infer))
  (ag_bel (bel_type moment) (bel_pobj ?o) (bel_pname ?p) (bel_pval ?v))
  (ag_bel (bel_type moment) (bel_pobj ?o) (bel_pname ?p) (bel_pval ?w&~?v))
  (not (invalid-input))
  => (assert (invalid-input)))

; Valideaza schema si leaga obiectele: vehicul, banda, drum si trecere.
(defrule AGENT::read-unsignalized-crosswalk
  (declare (salience 50))
  (stage (phase infer))
  (not (invalid-input))
  (ag_bel (bel_type moment) (bel_pobj ev1) (bel_pname isa) (bel_pval event))
  (ag_bel (bel_type moment) (bel_pobj road1) (bel_pname isa) (bel_pval road))
  (ag_bel (bel_type moment) (bel_pobj road1) (bel_pname partof) (bel_pval ev1))
  (ag_bel (bel_type moment) (bel_pobj lane1) (bel_pname isa) (bel_pval lane))
  (ag_bel (bel_type moment) (bel_pobj lane1) (bel_pname partof) (bel_pval road1))
  (ag_bel (bel_type moment) (bel_pobj car1) (bel_pname isa) (bel_pval car))
  (ag_bel (bel_type moment) (bel_pobj car1) (bel_pname partof) (bel_pval lane1))
  (ag_bel (bel_type moment) (bel_pobj crosswalk1) (bel_pname isa) (bel_pval crosswalk))
  (ag_bel (bel_type moment) (bel_pobj crosswalk1) (bel_pname partof) (bel_pval road1))
  (ag_bel (bel_type moment) (bel_pobj crosswalk1) (bel_pname distance_to_car1) (bel_pval ?d))
  (ag_bel (bel_type moment) (bel_pobj car1) (bel_pname speed) (bel_pval ?v))
  (ag_bel (bel_type moment) (bel_pobj crosswalk1) (bel_pname pedestrian_state) (bel_pval ?p))
  (test (and (numberp ?d) (numberp ?v)))
  (test (and (>= ?d 0) (<= ?d 100) (>= ?v 0) (<= ?v 70)))
  (test (or (eq ?p clear) (eq ?p approaching) (eq ?p on_crosswalk) (eq ?p unknown)))
  (not (scene))
  (ag_bel (bel_type moment) (bel_pobj crosswalk1) (bel_pname signalized) (bel_pval no))
  =>
  (assert (scene (distance ?d) (speed ?v) (pedestrian ?p) (signal none))))

(defrule AGENT::read-signalized-crosswalk
  (declare (salience 50))
  (stage (phase infer))
  (not (invalid-input))
  (ag_bel (bel_type moment) (bel_pobj ev1) (bel_pname isa) (bel_pval event))
  (ag_bel (bel_type moment) (bel_pobj road1) (bel_pname isa) (bel_pval road))
  (ag_bel (bel_type moment) (bel_pobj road1) (bel_pname partof) (bel_pval ev1))
  (ag_bel (bel_type moment) (bel_pobj lane1) (bel_pname isa) (bel_pval lane))
  (ag_bel (bel_type moment) (bel_pobj lane1) (bel_pname partof) (bel_pval road1))
  (ag_bel (bel_type moment) (bel_pobj car1) (bel_pname isa) (bel_pval car))
  (ag_bel (bel_type moment) (bel_pobj car1) (bel_pname partof) (bel_pval lane1))
  (ag_bel (bel_type moment) (bel_pobj crosswalk1) (bel_pname isa) (bel_pval crosswalk))
  (ag_bel (bel_type moment) (bel_pobj crosswalk1) (bel_pname partof) (bel_pval road1))
  (ag_bel (bel_type moment) (bel_pobj crosswalk1) (bel_pname distance_to_car1) (bel_pval ?d))
  (ag_bel (bel_type moment) (bel_pobj car1) (bel_pname speed) (bel_pval ?v))
  (ag_bel (bel_type moment) (bel_pobj crosswalk1) (bel_pname pedestrian_state) (bel_pval ?p))
  (test (and (numberp ?d) (numberp ?v)))
  (test (and (>= ?d 0) (<= ?d 100) (>= ?v 0) (<= ?v 70)))
  (test (or (eq ?p clear) (eq ?p approaching) (eq ?p on_crosswalk) (eq ?p unknown)))
  (not (scene))
  (ag_bel (bel_type moment) (bel_pobj crosswalk1) (bel_pname signalized) (bel_pval yes))
  (ag_bel (bel_type moment) (bel_pobj traffic_light1) (bel_pname isa) (bel_pval traffic_light))
  (ag_bel (bel_type moment) (bel_pobj traffic_light1) (bel_pname partof) (bel_pval crosswalk1))
  (ag_bel (bel_type moment) (bel_pobj traffic_light1) (bel_pname color) (bel_pval ?c))
  (test (or (eq ?c red) (eq ?c yellow) (eq ?c green) (eq ?c unknown)))
  =>
  (assert (scene (distance ?d) (speed ?v) (pedestrian ?p) (signal ?c))))

; Detecteaza nepotrivirea dintre rezumatul perceptiei si un pieton observat.
(defrule AGENT::pedestrian-summary-conflict
  (declare (salience 45))
  (stage (phase infer))
  (scene (pedestrian ?state))
  (ag_bel (bel_type moment) (bel_pobj ?o) (bel_pname isa) (bel_pval pedestrian))
  (ag_bel (bel_type moment) (bel_pobj ?o) (bel_pname associated_crosswalk) (bel_pval crosswalk1))
  (ag_bel (bel_type moment) (bel_pobj ?o) (bel_pname position) (bel_pval ?position))
  (test (or (and (eq ?state clear) (or (eq ?position approaching) (eq ?position on_crosswalk)))
            (and (eq ?state approaching) (eq ?position on_crosswalk))))
  (not (invalid-input))
  => (assert (invalid-input)))

; Reguli de conduita. STOP este tinta de oprire inainte de marcaj,
; nu o comanda de franare instantanee. SLOW cere reevaluare, nu aprobare de trecere.
(defrule AGENT::yield-to-crossing-pedestrian
  (declare (salience 40))
  (stage (phase infer))
  (ASK crosswalk-maneuver)
  (not (decision))
  (not (invalid-input))
  (scene (pedestrian on_crosswalk))
  =>
  (assert (decision (action STOP) (reason pedestrian-crossing))))

(defrule AGENT::stop-at-red
  (declare (salience 39))
  (stage (phase infer))
  (ASK crosswalk-maneuver)
  (not (decision))
  (not (invalid-input))
  (scene (signal red) (pedestrian ~on_crosswalk))
  =>
  (assert (decision (action STOP) (reason red-light))))

(defrule AGENT::stop-uncertain-observation
  (declare (salience 38))
  (stage (phase infer))
  (ASK crosswalk-maneuver)
  (not (decision))
  (not (invalid-input))
  (scene (signal ?c&~red) (pedestrian ?p&~on_crosswalk))
  (test (or (eq ?c unknown) (eq ?p unknown)))
  =>
  (assert (decision (action STOP) (reason unknown-observation))))

(defrule AGENT::stop-approaching-pedestrian-near
  (declare (salience 30))
  (stage (phase infer))
  (ASK crosswalk-maneuver)
  (not (decision))
  (not (invalid-input))
  (scene (signal ?c&~red&~unknown) (pedestrian approaching) (distance ?d) (speed ?v))
  (test (<= ?d (approach-distance ?v)))
  =>
  (assert (decision (action STOP) (reason approaching-near))))

(defrule AGENT::slow-approaching-pedestrian-far
  (declare (salience 30))
  (stage (phase infer))
  (ASK crosswalk-maneuver)
  (not (decision))
  (not (invalid-input))
  (scene (signal ?c&~red&~unknown) (pedestrian approaching) (distance ?d) (speed ?v))
  (test (> ?d (approach-distance ?v)))
  =>
  (assert (decision (action SLOW) (reason approaching-far))))

(defrule AGENT::stop-at-yellow-near
  (declare (salience 30))
  (stage (phase infer))
  (ASK crosswalk-maneuver)
  (not (decision))
  (not (invalid-input))
  (scene (signal yellow) (pedestrian clear) (distance ?d) (speed ?v))
  (test (<= ?d (approach-distance ?v)))
  =>
  (assert (decision (action STOP) (reason yellow-near))))

(defrule AGENT::slow-to-stop-at-yellow-far
  (declare (salience 30))
  (stage (phase infer))
  (ASK crosswalk-maneuver)
  (not (decision))
  (not (invalid-input))
  (scene (signal yellow) (pedestrian clear) (distance ?d) (speed ?v))
  (test (> ?d (approach-distance ?v)))
  =>
  (assert (decision (action SLOW) (reason yellow-far))))

(defrule AGENT::continue-clear-crosswalk
  (declare (salience 30))
  (stage (phase infer))
  (ASK crosswalk-maneuver)
  (not (decision))
  (not (invalid-input))
  (scene (signal ?c) (pedestrian clear))
  (test (or (eq ?c none) (eq ?c green)))
  =>
  (assert (decision (action CONTINUE) (reason clear-crosswalk))))

; Fallback conservator: date lipsa, contradictorii sau in afara domeniului.
(defrule AGENT::stop-invalid-scene
  (declare (salience -10))
  (stage (phase infer))
  (ASK crosswalk-maneuver)
  (not (decision))
  (or (invalid-input) (not (scene)))
  =>
  (assert (decision (action STOP) (reason invalid-or-incomplete))))

; Validarea manevrei foloseste un fapt ag_bel, nu un IF in RHS.
(defrule AGENT::allow-crossing
  (declare (salience -20))
  (stage (phase infer))
  (ASK crosswalk-maneuver)
  (decision (action CONTINUE))
  =>
  (assert (ag_bel (bel_type moment) (bel_pobj car1)
                  (bel_pname crosswalk-maneuver) (bel_pval allowed))))

(defrule AGENT::prohibit-crossing
  (declare (salience -20))
  (stage (phase infer))
  (ASK crosswalk-maneuver)
  (decision (action ?a))
  (test (or (eq ?a STOP) (eq ?a SLOW)))
  =>
  (assert (ag_bel (bel_type moment) (bel_pobj car1)
                  (bel_pname crosswalk-maneuver) (bel_pval prohibited))))

; Masureaza durata AGENT per cadru. Switch in headers.clp.
(defrule AGENT::measure-cycle
  (declare (salience -30))
  (stage (phase infer))
  (percepts-ready (scenario ?s) (frame ?n))
  (cycle-clock (started ?start))
  (ag_bel (bel_type moment) (bel_pobj car1) (bel_pname crosswalk-maneuver))
  (test (eq ?*ag-measure-time* TRUE))
  =>
  (bind ?elapsed (- (time) ?start))
  (printout t "TIME," ?s "," ?n ",crosswalk-maneuver," ?elapsed crlf))

(defrule AGENT::report-decision
  (declare (salience -40))
  ?st <- (stage (phase infer))
  (percepts-ready (scenario ?s) (frame ?n))
  (decision (action ?a) (reason ?r))
  (ag_bel (bel_type moment) (bel_pobj car1) (bel_pname crosswalk-maneuver) (bel_pval ?valid))
  =>
  (printout t "RESULT," ?s "," ?n ",crosswalk-maneuver," ?a "," ?valid "," ?r crlf)
  (modify ?st (phase cleanup)))

; Elimina datele auxiliare din ciclul terminat; ag_bel ramane vizibil pana la urmatorul ciclu.
(defrule AGENT::cleanup-scene
  (declare (salience 20))
  (stage (phase cleanup))
  ?f <- (scene)
  => (retract ?f))

(defrule AGENT::cleanup-decision
  (declare (salience 20))
  (stage (phase cleanup))
  ?f <- (decision)
  => (retract ?f))

(defrule AGENT::cleanup-clock
  (declare (salience 20))
  (stage (phase cleanup))
  ?f <- (cycle-clock)
  => (retract ?f))

(defrule AGENT::cleanup-invalid
  (declare (salience 20))
  (stage (phase cleanup))
  ?f <- (invalid-input)
  => (retract ?f))

(defrule AGENT::notify-main
  (declare (salience -100))
  ?st <- (stage (phase cleanup))
  ?ready <- (percepts-ready (scenario ?s) (frame ?n))
  =>
  (retract ?st ?ready)
  (assert (agent-done (scenario ?s) (frame ?n))))
