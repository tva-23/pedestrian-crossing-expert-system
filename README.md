# Pedestrian Crossing Expert System

An intelligent rule-based decision support system for pedestrian
crossing maneuver validation, implementing modular knowledge
representation, automated reasoning, scenario-based testing
and computational performance analysis.

Developed as an academic engineering project at the Technical
University of Cluj-Napoca.

## Overview

The system evaluates whether a vehicle should enter a pedestrian
crossing based on environmental observations, vehicle speed,
pedestrian presence, traffic light conditions and estimated
stopping distance.

The application uses a CLIPS-based inference engine to process
structured perceptions, construct situational beliefs and
generate context-aware driving recommendations.

The project focuses on explainable artificial intelligence,
knowledge-based systems and conservative decision-making
under uncertain or contradictory input conditions.

## Key Features

- Rule-based artificial intelligence using CLIPS
- Modular agent-oriented architecture
- 36 production rules
- Context-aware maneuver validation
- Dynamic stopping distance estimation
- Signalized and unsignalized crossing scenarios
- Detection of contradictory or incomplete observations
- Conservative decision-making under uncertainty
- Explainable decisions with explicit reasoning
- Automated functional testing
- Computational performance benchmarking
- Statistical analysis and CSV data export

## Technology Stack

| Technology | Purpose |
|---|---|
| CLIPS | Knowledge representation and inference |
| FuzzyCLIPS 6.10d | Inference engine runtime |
| Python | Automated testing and statistical analysis |
| Bash | Performance measurement automation |
| LaTeX | Technical documentation |
| CSV | Experimental results and reference datasets |
| Git | Version control |

The system uses classical CLIPS production rules rather than
native fuzzy membership functions.

## System Architecture

```mermaid
flowchart TD
    A[Scenario Input] --> B[MAIN Module]
    B --> C[Percept Manager]
    C --> D[Structured Perceptions]
    D --> E[Driver Agent]
    E --> F[Belief Construction]
    F --> G[Situation Validation]
    G --> H[Rule-Based Inference]
    H --> I[STOP]
    H --> J[SLOW]
    H --> K[CONTINUE]
    I --> L[Maneuver Validation]
    J --> L
    K --> L
    L --> M[Decision and Explanation]
    M --> N[Automated Testing and Evaluation]
```

## Decision-Making Model

The expert system evaluates four primary input variables:

| Input | Description |
|---|---|
| Vehicle speed | Current simulated speed in km/h |
| Crossing distance | Distance between vehicle and crossing |
| Pedestrian state | Clear, approaching, crossing or unknown |
| Traffic signal | Red, yellow, green, none or unknown |

The inference engine produces one of three decisions:

| Decision | Maneuver validity | Interpretation |
|---|---|---|
| CONTINUE | Allowed | Crossing entry is permitted within the model |
| SLOW | Prohibited | Reduce speed and reassess the situation |
| STOP | Prohibited | Aim to stop before the crossing |

Every decision includes a symbolic explanation identifying
the condition responsible for the selected action.

### Stopping Distance Estimation

The system estimates stopping distance using:

$$d_{stop} = v + \frac{v^2}{6} + 2$$

Where:

- v represents vehicle speed in meters per second.
- The reaction time assumption is one second.
- The assumed deceleration is 3 m/s².
- The additional safety margin is two meters.

The precaution threshold is calculated as:

$$d_{precaution} = \max(35, d_{stop})$$

These parameters are simplified modeling assumptions,
not legally established or experimentally certified
vehicle safety thresholds.

## Core Components

| Component | Responsibility |
|---|---|
| MAIN-rules.clp | Scenario execution and cycle coordination |
| PERCEPT-MANAGER.clp | Environmental perception processing |
| DRIVER-AGENT.clp | Belief generation and decision inference |
| headers.clp | Modules, templates and global configuration |
| initials.clp | Initial system state |
| maneuverValidityASK.clp | Maneuver validation request |
| run_tests.py | Functional testing and benchmarking |
| verify_structure.py | Static structure and consistency checks |
| masuratori.sh | Automated performance measurement |

## Experimental Validation

The project includes three primary scenarios and an extended
test suite designed to evaluate different traffic conditions,
pedestrian behavior and invalid input combinations.

### Functional Testing Results

The recorded test results match all 123 reference decisions,
including their associated validity states and explanations.

| Scenario | Test frames | CONTINUE | SLOW | STOP |
|---|---:|---:|---:|---:|
| Scenario 1 | 35 | 35 | 0 | 0 |
| Scenario 2 | 35 | 15 | 5 | 15 |
| Scenario 3 | 35 | 16 | 4 | 15 |
| Extended tests | 18 | 2 | 3 | 13 |
| Total | 123 | 68 | 12 | 43 |

**Recorded validation result: 123/123 matching test frames.**

The extended test suite evaluates unknown observations,
contradictory inputs and additional boundary conditions.

### Performance Evaluation

The three primary scenarios were executed five times each,
producing 525 computational timing measurements.

| Scenario | Measurements | Mean processing time | Mean per-frame standard deviation |
|---|---:|---:|---:|
| Scenario 1 | 175 | 40.57 µs | 6.24 µs |
| Scenario 2 | 175 | 36.83 µs | 2.83 µs |
| Scenario 3 | 175 | 37.15 µs | 1.49 µs |

Measurements were collected internally through the CLIPS
time function on an ARM64 macOS environment.

The measured interval includes agent housekeeping,
perception-to-belief conversion and inference, rather than
external file loading or complete application startup.

These results demonstrate the computational behavior of the
tested rule base under controlled simulated conditions.

Detailed results are available in the `rezultate/` directory.

## Getting Started

### Prerequisites

- CLIPS-compatible inference engine
- FuzzyCLIPS 6.10d (used in the recorded experiments)
- Python 3 for automated testing
- Bash for performance measurement
- LaTeX distribution for compiling documentation (optional)

### Clone the Repository

```bash
git clone https://github.com/tva-23/pedestrian-crossing-expert-system.git
cd pedestrian-crossing-expert-system
```

### Run the Expert System

Launch the installed inference engine:

```bash
fz_clips
```

Inside the CLIPS console:

```clips
(batch "go")
```

Run individual scenarios:

```clips
(batch "go_s1")
(batch "go_s2")
(batch "go_s3")
```

Run extended validation scenarios:

```clips
(batch "go_extended")
```

### Inference Demonstration

To inspect rule activation and the resulting agent facts:

```clips
(batch "demo")
```

### Automated Testing

Perform static structural validation:

```bash
python3 verify_structure.py
```

Execute the complete functional test suite:

```bash
python3 run_tests.py fz_clips
```

### Performance Benchmark

```bash
bash masuratori.sh fz_clips
```

If the inference engine is not available in PATH, provide
its absolute executable path.

## Experimental Output

| File | Description |
|---|---|
| expected.csv | Reference decisions and expected reasoning |
| decizii_test.csv | Recorded functional test decisions |
| decizii_masuratori.csv | Decisions from benchmark executions |
| masuratori_brute.csv | Raw computational timing measurements |
| medie_disp_dev.csv | Mean, variance and standard deviation |
| rezumat_performanta.csv | Scenario-level performance summary |

Generated experimental results are stored in `rezultate/`.

## Project Structure

    .
    ├── DRIVER-AGENT.clp
    ├── PERCEPT-MANAGER.clp
    ├── MAIN-rules.clp
    ├── headers.clp
    ├── initials.clp
    ├── maneuverValidityASK.clp
    ├── go
    ├── go_s1
    ├── go_s2
    ├── go_s3
    ├── go_extended
    ├── demo
    ├── load_project
    ├── s1/
    ├── s2/
    ├── s3/
    ├── tests/
    │   └── extended/
    ├── rezultate/
    ├── expected.csv
    ├── run_tests.py
    ├── verify_structure.py
    ├── masuratori.sh
    ├── Documentatie.tex
    └── Documentatie.pdf

## Engineering Concepts

- Knowledge-based artificial intelligence
- Expert systems
- Symbolic reasoning
- Production rule systems
- Agent-oriented architectures
- Explainable artificial intelligence
- Decision support systems
- Automotive software modeling
- Safety-oriented decision logic
- Functional verification and validation
- Computational performance analysis
- Statistical evaluation

## Current Limitations

- Input observations are supplied through simulated scenarios,
  rather than physical vehicle sensors.
- The stopping distance model uses simplified assumptions.
- The application does not implement physical vehicle control.
- The system uses classical rule-based inference, not machine
  learning or native fuzzy inference.
- The test results apply only to the evaluated scenarios.
- Compatibility with the official Tictac 6.12 distribution
  has not been established.

This application is an academic research and simulation
prototype. It is not a certified automotive safety system
and must not be used to control a real vehicle.

## Author

**Tudor Vlad Andrei**

Computer Engineering Student

Technical University of Cluj-Napoca

Academic Year 2026–2027

GitHub: https://github.com/tva-23
