; Interfata modulara reconstruita pe baza conventiilor din exemplele Tictac.
; Nu este distributia oficiala Tictac 6.12.
(defmodule MAIN
  (export deftemplate tic)
  (export deftemplate percepts-ready)
  (export deftemplate agent-done))
(defglobal ?*scenario* = "s1" ?*frame-count* = 35)
(deftemplate MAIN::tic (slot scenario) (slot frame))
(deftemplate MAIN::percepts-ready (slot scenario) (slot frame))
(deftemplate MAIN::agent-done (slot scenario) (slot frame))
(deftemplate MAIN::cycle (slot next) (slot phase))

(defmodule PERCEPT-MANAGER
  (import MAIN deftemplate tic)
  (import MAIN deftemplate percepts-ready)
  (export deftemplate timp)
  (export deftemplate ag_percept))
(deftemplate PERCEPT-MANAGER::timp (slot valoare))
(deftemplate PERCEPT-MANAGER::ag_percept
  (slot percept_pobj) (slot percept_pname) (slot percept_pval))
(deftemplate PERCEPT-MANAGER::load-status
  (slot scenario) (slot frame) (slot result))

(defmodule AGENT
  (import MAIN deftemplate percepts-ready)
  (import MAIN deftemplate agent-done)
  (import PERCEPT-MANAGER deftemplate timp)
  (import PERCEPT-MANAGER deftemplate ag_percept))
(defglobal ?*ag-measure-time* = TRUE)
(deftemplate AGENT::ag_bel
  (slot bel_type) (slot bel_pobj) (slot bel_pname) (slot bel_pval))
(deftemplate AGENT::stage (slot phase))
(deftemplate AGENT::cycle-clock (slot started))
(deftemplate AGENT::invalid-input)
(deftemplate AGENT::scene
  (slot distance) (slot speed) (slot pedestrian) (slot signal))
(deftemplate AGENT::decision (slot action) (slot reason))
