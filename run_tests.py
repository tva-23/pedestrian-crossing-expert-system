#!/usr/bin/env python3
"""Run CLIPS itself; Python only launches the engine, checks output and summarizes.
No external timing or fabricated measurements are used.
"""
import argparse
import csv
import math
import platform
import re
import shutil
import statistics
import subprocess
import sys
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent
OUT = ROOT / 'rezultate'
MANEUVER = 'crosswalk-maneuver'
SCENARIOS = {'s1': 35, 's2': 35, 's3': 35, 'tests/extended': 18}
LOAD = (ROOT / 'load_project').read_text(encoding='utf-8')
RESULT_RE = re.compile(r'(?m)^[ \t]*(?:(?:FuzzyCLIPS|CLIPS)>[ \t]*)?RESULT,([^,\r\n]+),(\d+),crosswalk-maneuver,(STOP|SLOW|CONTINUE),(allowed|prohibited),([a-z-]+)\s*$')
TIME_RE = re.compile(r'(?m)^[ \t]*(?:(?:FuzzyCLIPS|CLIPS)>[ \t]*)?TIME,([^,\r\n]+),(\d+),crosswalk-maneuver,([-+0-9.eE]+)\s*$')
DONE_RE = re.compile(r'(?m)^[ \t]*(?:(?:FuzzyCLIPS|CLIPS)>[ \t]*)?DONE,([^,\r\n]+),(\d+)\s*$')
# CLIPS parser/evaluation diagnostics use [IDENTIFIER123]. The script also
# requires every expected RESULT, TIME (when enabled), and DONE marker.
ERROR_RE = re.compile(r'\[[A-Z][A-Z0-9_]*\d+\]|(?m:^[ \t]*ERROR,)|(?im:^\s*ERROR:)|(?im:^\s*FALSE\s*$)')


def write_csv(path, columns, rows):
    with path.open('w', newline='', encoding='utf-8') as file:
        writer = csv.writer(file)
        writer.writerow(columns)
        writer.writerows(rows)


def run_one(exe, scenario, repeat, measure, expected):
    n = SCENARIOS[scenario]
    # Input on stdin also works with the user's FuzzyCLIPS 6.10d executable.
    # Reset first; globals are configured afterwards, before AGENT activation.
    commands = LOAD + '\n(reset)\n(set-current-module MAIN)\n'
    commands += f'(bind ?*scenario* "{scenario}")\n(bind ?*frame-count* {n})\n'
    commands += '(set-current-module AGENT)\n(bind ?*ag-measure-time* '
    commands += ('TRUE' if measure else 'FALSE') + ')\n'
    commands += '(set-current-module MAIN)\n(focus MAIN)\n(run)\n(exit)\n'
    proc = subprocess.run([exe], input=commands, text=True, capture_output=True,
                          cwd=ROOT, timeout=90, errors='replace')
    log = proc.stdout + '\n' + proc.stderr
    stem = scenario.replace('/', '_')
    logfile = OUT / 'logs' / f'{stem}_r{repeat}.log'
    logfile.write_text(log, encoding='utf-8')
    if proc.returncode != 0:
        raise RuntimeError(f'{scenario} repetitia {repeat}: exit={proc.returncode}; vezi {logfile}')
    # FALSE can legitimately be printed as the return value of (bind ... FALSE)
    # for functional tests; parser errors and missing output remain checked.
    errors = [m.group().strip() for m in ERROR_RE.finditer(log) if m.group().strip() != 'FALSE']
    if errors:
        raise RuntimeError(f'{scenario} repetitia {repeat}: erori CLIPS {errors[:6]}; vezi {logfile}')
    result_matches = RESULT_RE.findall(log)
    time_matches = TIME_RE.findall(log)
    done_matches = DONE_RE.findall(log)
    if done_matches != [(scenario, str(n))]:
        raise RuntimeError(f'{scenario} repetitia {repeat}: marker DONE lipsa/incorect: {done_matches}; vezi {logfile}')
    if len(result_matches) != n:
        raise RuntimeError(f'{scenario} repetitia {repeat}: {len(result_matches)}/{n} decizii; vezi {logfile}')
    actual = []
    keys = set()
    for s, frame, decision, validity, reason in result_matches:
        key = (s, int(frame))
        if s != scenario or key in keys or key not in expected:
            raise RuntimeError(f'Cadru neasteptat sau duplicat: {key}; vezi {logfile}')
        keys.add(key)
        ref = expected[key]
        got = (decision, validity, reason)
        wanted = tuple(ref[k] for k in ('decision', 'validity', 'reason'))
        if got != wanted:
            raise RuntimeError(f'{key}: primit {got}, asteptat {wanted}; vezi {logfile}')
        actual.append([s, int(frame), MANEUVER, repeat, *got])
    if keys != {(scenario, k) for k in range(1, n + 1)}:
        raise RuntimeError(f'{scenario}: lipsesc cadre; vezi {logfile}')
    times = {}
    for s, frame, raw in time_matches:
        key = (s, int(frame))
        seconds = float(raw)
        if key in times or key not in keys or not math.isfinite(seconds) or seconds < 0:
            raise RuntimeError(f'Masuratoare invalida: {key} {raw}; vezi {logfile}')
        times[key] = seconds
    if measure and set(times) != keys:
        raise RuntimeError(f'{scenario} repetitia {repeat}: {len(times)}/{n} masuratori TIME; vezi {logfile}')
    if not measure and times:
        raise RuntimeError(f'Switch TIME dezactivat, dar exista masuratori; vezi {logfile}')
    print(f'{scenario}: repetitia {repeat}: {n}/{n} decizii corecte; TIME={len(times)}')
    return actual, times


def summarize_measurements(timings, results):
    raw_rows, stats_rows, scenario_rows = [], [], []
    groups = defaultdict(list)
    for (s, frame), observations in timings.items():
        if len(observations) != 5:
            raise RuntimeError(f'{s} t{frame}: se asteapta 5 repetitii')
        for rep, value in observations:
            raw_rows.append([s, frame, MANEUVER, rep, f'{value:.12g}'])
        values = [value for _, value in observations]
        mean = statistics.mean(values)
        variance = statistics.variance(values)
        stdev = math.sqrt(variance)
        stats_rows.append([s, frame, MANEUVER, 5, *(f'{x:.12g}' for x in values),
                           f'{mean:.12g}', f'{variance:.12g}', f'{stdev:.12g}'])
        groups[s].append((mean, stdev, values))
    for s in ('s1', 's2', 's3'):
        group = groups[s]
        means = [mean for mean, _, _ in group]
        all_values = [value for _, _, values in group for value in values]
        scenario_rows.append([s, MANEUVER, len(group), len(all_values),
                              f'{statistics.mean(means):.12g}',
                              f'{statistics.mean([sd for _, sd, _ in group]):.12g}',
                              f'{min(all_values):.12g}', f'{max(all_values):.12g}',
                              sum(v == 0 for v in all_values)])
    write_csv(OUT / 'masuratori_brute.csv', ['scenario', 'frame', 'maneuver', 'repeat', 'seconds'], raw_rows)
    write_csv(OUT / 'medie_disp_dev.csv', ['scenario', 'frame', 'maneuver', 'k', 't1_s', 't2_s', 't3_s', 't4_s', 't5_s', 'mean_s', 'sample_variance_s2', 'sample_stdev_s'], stats_rows)
    write_csv(OUT / 'rezumat_performanta.csv', ['scenario', 'maneuver', 'frames', 'measurements', 'mean_per_frame_s', 'mean_of_frame_stdev_s', 'min_s', 'max_s', 'zeros'], scenario_rows)
    # Produce a small LaTeX fragment that the documentation imports. Never use
    # reference/estimated durations as measured data. Scientific format avoids
    # hiding very small values due to rounding.
    lines = [r'\begin{center}', r'\begin{tabular}{lrrrrr}', r'\toprule',
             r'Scenariu & Cadre & Măs. & Medie ($\mu$s) & SD med. ($\mu$s) & Zero \\', r'\midrule']
    for s, _, frames, count, mean, sd, _, _, zeros in scenario_rows:
        lines.append(f'{s} & {frames} & {count} & {float(mean)*1e6:.6g} & {float(sd)*1e6:.6g} & {zeros}' + r' \\')
    lines += [r'\bottomrule', r'\end{tabular}', r'\end{center}',
              r'Măsurători CLIPS: cinci rulări independente pe scenariu, un timp per cadru. Rezultatele așteptate au coincis cu toate cele 525 de rezultate măsurate. Valorile detaliate sunt în \texttt{rezultate/medie\_disp\_dev.csv}.']
    if any(row[-1] for row in scenario_rows):
        lines.append(r'Au apărut timpi zero din cauza rezoluției ceasului sau a duratei foarte mici; nu sunt interpretați drept absența costului de calcul.')
    (OUT / 'performance.tex').write_text('\n'.join(lines) + '\n', encoding='utf-8')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('engine', nargs='?', default='fz_clips', help='CLIPS executable, e.g. fz_clips or /path/to/clips')
    parser.add_argument('--measure', action='store_true', help='5 independent runs of each main scenario, 525 measurements via CLIPS time')
    args = parser.parse_args()
    exe = str(Path(args.engine).expanduser().resolve()) if '/' in args.engine else shutil.which(args.engine)
    if not exe or not Path(exe).is_file():
        parser.error(f'Executabilul {args.engine!r} nu a fost gasit. Indica o cale absoluta sau pune-l in PATH.')
    OUT.mkdir(exist_ok=True)
    (OUT / 'logs').mkdir(exist_ok=True)
    # Invalidate old summary before beginning a new measurement series.
    if args.measure:
        for name in ('masuratori_brute.csv', 'medie_disp_dev.csv', 'rezumat_performanta.csv'):
            (OUT / name).unlink(missing_ok=True)
        (OUT / 'performance.tex').write_text(r'\textbf{Măsurători în curs sau incomplete.} Rulați scriptul până la final; nu există rezultate validate pentru această serie.'+'\n', encoding='utf-8')
    with (ROOT / 'expected.csv').open(encoding='utf-8', newline='') as f:
        expected = {(r['scenario'], int(r['frame'])): r for r in csv.DictReader(f)}
    runs = 5 if args.measure else 1
    scenarios = ('s1', 's2', 's3') if args.measure else tuple(SCENARIOS)
    all_results = []
    timings = defaultdict(list)
    try:
        for s in scenarios:
            for rep in range(1, runs + 1):
                results, times = run_one(exe, s, rep, args.measure, expected)
                all_results.extend(results)
                for key, value in times.items():
                    timings[key].append((rep, value))
    except (RuntimeError, subprocess.TimeoutExpired, OSError, ValueError) as e:
        print(f'TEST FAILED: {e}', file=sys.stderr)
        return 1
    fields = ['scenario', 'frame', 'maneuver', 'repeat', 'decision', 'validity', 'reason']
    write_csv(OUT / ('decizii_masuratori.csv' if args.measure else 'decizii_test.csv'), fields, all_results)
    if args.measure:
        assert len(all_results) == 525 and len(timings) == 105
        summarize_measurements(timings, all_results)
        print('525/525 masuratori; 105 statistici per cadru. Vezi rezultate/.')
    else:
        assert len(all_results) == 123
        count = Counter(row[4] for row in all_results)
        print(f'123/123 cadre validate (105 principale + 18 suplimentare). {dict(count)}')
    # Environment of the measurement, for reproducibility.
    (OUT / ('mediu_masuratori.txt' if args.measure else 'mediu_test.txt')).write_text(
        f'Engine: {exe}\nPlatform: {platform.platform()}\nMachine: {platform.machine()}\nPython: {platform.python_version()}\n', encoding='utf-8')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
