# Learn: the tutorial and the quiz

The scripts of this toolkit save typing. This folder teaches **what they type**:
the raw commands of `kubectl`, `helm`, `az`, `docker`, `podman`, `kind` and
`istioctl`, and how to find and fix what breaks - by hand.

| File | What it is |
|---|---|
| [tutorial.html](tutorial.html) | The tutorial as one page with a menu, Copy buttons and a Docker/Podman switch |
| [TUTORIAL.md](TUTORIAL.md) | The same tutorial as Markdown text |
| [quiz.html](quiz.html) | The quiz: 115 questions, hints with the commands, a score that is kept, a certificate from 75% |
| `content/` | The source of all three: one YAML file per chapter |
| `src/` | The two page templates and the styles (Tailwind CSS, compiled) |

Open the two `.html` files in a browser - a double click is enough. They need
no server and **no network**: styles and scripts are inside the files, nothing
is loaded from a CDN. That also makes them usable in an air-gapped place.

## The tutorial

It is written for a reader of about twelve years and up, and it is built in
the same order every time:

1. **One example from start to finish** (13 steps): build a tiny web image,
   run it, put it into a kind cluster, open it, break it, find the cause, go
   back, upgrade, clean up. Every step for Docker and for Podman.
2. **22 chapters**, one per area. Each has a picture to hold on to, the
   background, the words to know, the commands, the options with their good
   and bad sides, good habits, and **fix-it cards**: a problem, how to look at
   it, how to fix it.
3. **Quick tables**: an error number or a pod state, and the chapter to read.

Each chapter ends with the folders of the toolkit scripts that run the same
commands for you.

## The quiz

| | |
|---|---|
| Questions | 115, in 22 areas. Every question is a fix-it card of the tutorial |
| Short exam | 2 questions from every area, picked by chance: 44 questions |
| Full exam | all 115 questions |
| Practice | every question of the areas you tick; does not count for the certificate |
| Pass mark | **75% right** in an exam: 33 of 44, or 87 of 115 |
| Hint | first the commands to **look** with; asked a second time, the steps that **fix** it. Always commands typed by hand, never a toolkit script |
| After each answer | right or wrong, why, how to look, how to fix, and a link into the tutorial |
| Score | kept in this browser (local storage, key `k8s-toolkit-quiz-v1`): the report card per area, the best exam, an unfinished round, your name, Docker or Podman |
| Certificate | with your name, the score, the date and a number. **Print** it (one landscape page; "Save as PDF" in the print dialog gives a PDF) or **download** it as a PNG picture. The picture is also shown on the page, for browsers that do not start a download |
| Docker or Podman | one switch; the image commands change everywhere |
| Keyboard | `A` to `D` answer, `H` opens the hint |

Things to know:

- The score never leaves your computer. Nothing is sent anywhere.
- A private window, or a browser that blocks storage, keeps nothing. The page
  says so, and the quiz still works until you close it.
- "Wipe my score" removes everything the quiz stored, after asking.
- The certificate is a **self-study** certificate, and it says so. Hints are
  allowed, and anyone can change what a browser has stored. It shows that you
  worked through the questions; it is not an official certification.

## Change the content

Edit the YAML files in `content/`, then build:

```bash
python3 tools/build-learn.py                 # writes TUTORIAL.md, tutorial.html and quiz.html
python3 tools/build-learn.py --check         # writes nothing; fails when a file is out of date
python3 tools/build-learn.py --verify-tools  # also compares every kubectl, helm and docker line with the help of your tools
```

```bat
rem Windows
python tools\build-learn.py
python tools\build-learn.py --check
```

The build needs Python 3 with PyYAML and nothing else. It refuses content that
breaks one of these rules:

- plain ASCII text, and every id is used once;
- a chapter has at least four questions; a question has four different
  options, and the **first** one is the right answer (the page shuffles them);
- every question shows at least one command to look and one to fix;
- a command starts with a real command-line tool. The name of a toolkit script
  or a path under `scripts/` is refused: the tutorial shows what is typed by
  hand;
- a step that uses `docker` has a `podman:` version;
- every style class the pages use exists in the compiled styles, and no page
  refers to a file on the network.

It also reports the reading level (average sentence length, share of long
words) and in how many questions the right answer is clearly the longest
option - that number should stay at zero, or the quiz can be guessed.

### A chapter file

```yaml
id: pods                      # the address: tutorial.html#pods
title: "Pods, logs and errors"
short: "Pods"
scripts: [07-pods, 08-logs]   # the toolkit folders that automate this area
picture: "An everyday picture of the idea."
background: ["A paragraph.", "Another one."]      # `code`, **bold**, *italic*
terms: [["word", "what it means"]]
commands:
  - title: "What the commands are for"
    text: "An optional sentence."
    cmd: |
      docker images
    podman: |
      podman images
options: [{name: "A choice", pros: ["good"], cons: ["not so good"]}]
best: ["A good habit."]
questions:
  - id: pods-crashloop
    problem: "The title of the fix-it card."
    q: "The situation, ending with a question."
    options: ["The right answer", "A wrong one", "A wrong one", "A wrong one"]
    why: "The reason."
    look: [{text: "What to look at.", cmd: "kubectl describe pod POD -n demo"}]
    fix:  [{text: "What to change.", cmd: "kubectl rollout undo deployment/NAME -n demo"}]
```

### The styles

The pages use [Tailwind CSS](https://tailwindcss.com) 4.3.5. It is compiled
once, and the result (`src/tailwind.css`, about 21 KB) is written into both
pages. You only need Node.js when you use a class that is not compiled yet -
the build then tells you which one:

```bash
mkdir tailwind-tools && cd tailwind-tools
npm install tailwindcss@4.3.5 @tailwindcss/cli@4.3.5
cd ..
python3 tools/build-learn.py --tailwind-dir tailwind-tools
```

The toolkit installs nothing by itself; the two `npm` packages are your
decision, and the folder can be anywhere.

## Test

```bash
node tests/learn/browser-test.js             # 29 checks in a headless Chromium
node tests/learn/browser-test.js --record    # also writes tests/results/suites/learn.tsv
```

The test needs Node.js 20 or newer and the package `playwright` with its
Chromium. Without them the browser checks are reported as NOT RUN.

What is checked there: no network request, the score and an unfinished round
after a reload, the pass mark (one right answer below 75%: no certificate;
exactly 75%: certificate), printing on one landscape page, the PNG download,
the hint in two steps, practice without certificate, the Docker/Podman switch,
the keyboard, wiping the score, a browser without storage, a phone-sized
window, and every link between the quiz, the tutorial and the script folders.

What is **not** checked: the `podman`, `kind`, `az` and `istioctl` commands
were not run - those tools were not available where the tutorial was written.
The `docker` lines were only compared with the help of a Docker client; no
engine ran, so no image was built. Only Chromium was used; Firefox and Safari
were not tried. [TEST-RESULTS.md](../TEST-RESULTS.md), section 5.5, has the
details.
