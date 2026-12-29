"""Guide 46 and its diagrams. See docs_content.py.

Keep sentences short and words plain: the guides are written for readers at a
middle-school reading level.
"""


def register(doc, dia):
    dia('image-upgrade-lanes', 'Two lanes: the version in use and the version on trial', '''
flowchart LR
  U["User"] --> GW["Istio gateway"]
  C["Caller inside the mesh"] --> SC["Sidecar of the caller"]
  GW --> R{{"Route with shares (VirtualService)"}}
  SC --> R
  R -->|"90 of 100 requests"| S1
  R -->|"10 of 100 requests"| S2
  subgraph ML["Main lane: version in use"]
    S1["Service NAME"] --> P1["Pod 1.0.0"]
    S1 --> P2["Pod 1.0.0"]
  end
  subgraph NL["New lane: version on trial"]
    S2["Service NAME-candidate"] --> P3["Pod 1.0.1"]
    S2 --> P4["Pod 1.0.1"]
  end
  T["Test pod"] -->|"tests, before any user"| S2
''')
    dia('image-upgrade-sequence', 'What upgrade-image does, step by step', '''
sequenceDiagram
  participant Y as You
  participant T as upgrade-image
  participant K as Helm and Kubernetes
  participant I as Istio routes
  participant L as Image list
  Y->>T: upgrade-image --name NAME --tag 1.0.1
  T->>K: Step 1 - start the new lane NAME-candidate
  K-->>T: its pods are Ready
  T->>K: Step 2 - test the new lane (pods, health, smoke request)
  K-->>T: all tests passed
  loop Step 3 - for every share, for example 10, 50, 100
    T->>I: send this share of the requests to the new lane
    T->>K: wait, then look at the new lane
    K-->>T: healthy
  end
  T->>K: Step 4 - upgrade the main release to 1.0.1
  T->>I: all requests back to the main lane
  T->>K: remove the new lane
  T->>L: current is 1.0.1, previous is 1.0.0
  T-->>Y: Done
  Note over T,I: A failed test or an unhealthy lane sends every request back to the main lane
''')
    dia('image-upgrade-states', 'Where an upgrade can stand, and the way back from each place', '''
stateDiagram-v2
  [*] --> OneLane
  OneLane: One lane. Version 1.0.0 serves everybody
  TwoLanes: Two lanes. The new version runs and gets no requests
  Moving: Requests move to the new lane in steps
  Held: All requests on the new lane. The old version still runs
  Finished: One lane. Version 1.0.1 serves everybody
  OneLane --> TwoLanes: start-image-upgrade
  TwoLanes --> Moving: test-image-candidate, then shift-image-traffic
  Moving --> Held: last step reached
  Held --> Finished: promote-image-upgrade
  TwoLanes --> OneLane: rollback-image-upgrade
  Moving --> OneLane: unhealthy, or rollback-image-upgrade
  Held --> OneLane: rollback-image-upgrade, in seconds
  Finished --> OneLane: rollback-image-upgrade rolls the previous version out again
  Finished --> [*]
''')

    doc(46, 'Image-List-and-Upgrades', 'Image List and Upgrades', 'images',
        'One list of the image versions in use, and one safe way to change a version: the new version starts next to the old one, is tested, gets the requests step by step - and there is always a way back.',
        ['Every service runs from a **container image**, and every image has a **version** (its tag, for example `1.0.0`). This guide is about two things.',
         '**The image list.** One file, `config/images.yaml`, says which version every service runs. It is the one place to look, and the one place that changes when a version changes.',
         '**The upgrade.** One command, `upgrade-image`, brings a service to a new version without downtime. It starts the new version next to the running one, tests it, lets Istio move the requests over in steps, and goes back by itself when something is wrong.'],
        ['Without a list, the answer to "which version is live?" is spread over many commands and many heads. With a list, it is one line - and `compare-images` tells you whether the cluster agrees with it.',
         'A plain upgrade replaces the running version. If the new version is broken, users notice first. Here the new version must prove itself **before** it gets a single user, then with a small share of the requests, and the old version stays ready the whole time.',
         'Going back must be easy, because it is needed at the worst moment. While an upgrade is running, going back is one command and takes seconds: the old version never stopped.'],
        ['**The list.** An entry in `config/images.yaml` has the image (`repository`), the version in use (`current`), the version before (`previous`) and how to roll out (`strategy`, `steps`). `list-images` shows the entries together with the versions the platform itself is pinned to (Keycloak, PostgreSQL, the Istio and KEDA charts ...), which live in `config/versions.yaml`. So no version is written in two places.',
         '**Two lanes.** During an upgrade a service has two lanes. The **main lane** is the Deployment and Service with the name of the service; it runs the version in use. The **new lane** is a second copy called NAME-candidate with the new version. The pods of the new lane are **not** behind the Service of the main lane. So a caller that nobody told about the new lane can never reach it by accident.',
         '**Step 1 - start.** `start-image-upgrade` installs the new lane as its own Helm release. It copies every setting of the running release and changes only the image version. It starts at least two pods, on different nodes when the cluster has them, and waits until they are Ready. No request goes there yet.',
         '**Step 2 - test.** `test-image-candidate` looks at the new lane before any user does: every pod Ready, no container restarted, the health address answers 200, and a harmless "smoke" request gets the same HTTP status from the new version as from the current one. The test requests come from a test pod inside the cluster and go straight to the new lane.',
         '**Step 3 - move the requests.** `shift-image-traffic` tells Istio to send a share of the requests to the new lane: first 10 of 100, then 50, then all. After every step it waits and looks at the new lane again. At the first problem it sends every request back to the main lane and stops. Istio keeps the shares in **VirtualServices**; the script changes the weights there.',
         '**Step 4 - make it permanent.** `promote-image-upgrade` upgrades the main lane to the new version while all requests are on the new lane, moves the requests back to the main lane, waits a moment, removes the new lane and writes the new version into the image list (`current`), with the old one as `previous`.',
         '**One command.** `upgrade-image` runs the check and the four steps in order. Each step is also a script of its own, so you can drive by hand and stop where you like.',
         '**Which routes are changed.** Requests reach a service on two ways: from outside through the **gateway**, and from other pods **inside the mesh**. Istio applies a route where the request starts - at the gateway, or at the sidecar of the calling pod. So the script changes every plain route to the service that it finds, in all namespaces. If no route for callers inside the mesh exists, it writes one (called NAME-lanes) and removes it at the end. A route with subsets or with several destinations is left alone and named in a warning.',
         '**Canary or blue-green.** Steps like `10,50,100` are a **canary**: a small share goes first, as a test bird goes first into the mine. One step `100` is **blue-green**: everything switches at once, after the tests. A share is a share of requests, not of users. A user whose session lives in one pod should not jump between two versions, so `java-web-client` and `java-admin` switch in one step.',
         '**High availability.** No pod of the version in use is stopped before the new version has taken over. Each lane has at least two pods, spread over the nodes, and a PodDisruptionBudget, so that node maintenance cannot take all of them at once. Pods are replaced "new one first, then the old one goes".',
         '**Going back.** While the new lane exists, `rollback-image-upgrade` puts every route back to the main lane at once and then removes the new lane. The main lane was never changed, so this takes seconds. After `promote-image-upgrade` the old version is gone; the same script then rolls the previous version out again with the same safe process. `upgrade-image --hold` stops before step 4, so that the fast way back stays open as long as you want.',
         '**A look before going back.** Requests are only sent back to a lane that can answer them. Before a script moves requests to the main lane it counts the Ready pods there. If there is none - somebody or an autoscaler scaled the main lane to zero - while the new lane still answers, the script stops with exit code 15 and changes nothing, because every request would fail. Start the main lane (`scale-deployment`, or its autoscaler) and run the script again. `--force` on `rollback-image-upgrade` and `set-image-traffic` sends the requests back anyway, for the rare case that the new version must not get another request, whatever the cost.',
         '**Services with an autoscaler.** An autoscaler (a HorizontalPodAutoscaler, or KEDA, which makes one for every ScaledObject) sets the number of pods of the main lane by its load. During an upgrade that has two effects. The new lane is not autoscaled: it keeps the pods it started with (as many as the main lane had at that moment, at least two, or `--replicas`). And while the new lane takes the requests, the main lane has none, so its autoscaler makes it smaller; when the requests come back - at the end, or when you go back - it has to grow again first. `check-image-upgrade-prerequisites` names such an autoscaler in a warning. For the time of the upgrade hold the size: `pause-scaled-object`, afterwards `resume-scaled-object`, or a higher minimum for a plain autoscaler (`update-hpa`). Short upgrades of a service with a steady load need nothing; a long `--hold` does.',
         '**Services without requests to move.** Some services have no HTTP requests that Istio could split: a program that only calls others, or a server whose TLS connection passes through the mesh unread. Their entry says `strategy: rolling`. `upgrade-image` then lets Kubernetes replace the pods one by one, and Helm puts the old version back when the new pods do not become Ready.',
         '**What this does not do.** It does not build or push images, and it does not undo database changes. A new version that changes the database must still work with the old one for a while - no route can fix that.',
         '**How far it was tested.** The scripts were run from end to end against the Kubernetes API of a simulated cluster with the real Istio resource definitions: lanes, tests, route changes, promotion and rollback, in Bash and in PowerShell. No Istio proxy carried requests there. Before you rely on it, run `run-image-upgrade-tests` on a test cluster with your own mesh.'],
        ['image-upgrade-lanes', 'image-upgrade-sequence', 'image-upgrade-states'],
        ['`kubectl` and `helm`.', 'The service was installed with the chart `helm/java-application` (every `deploy-java-*` script uses it).',
         'Istio with sidecars, and the routes of the service (see the Istio guides). Not needed for services with `strategy: rolling`.',
         'A test pod inside the cluster: `deploy-curl-test-pod`, or in a mesh with STRICT mutual TLS `deploy-mesh-test-pod`.',
         'The new image is reachable for the cluster (`load-java-image-kind` on Kind, `push-java-docker-image` with a registry).',
         'Room for twice the pods of the service while an upgrade runs.', 'Optional: Prometheus, so that the share of failed requests is watched too.'],
        ['See what the list says: `list-images`.', 'See what the cluster runs: `get-running-images`, and both side by side: `compare-images`.',
         'Check one service: `check-image-upgrade-prerequisites` with `--name java-api-server`.',
         'Look before you change anything: `upgrade-image` with `--name java-api-server --tag 1.0.1 --dry-run`.',
         'Upgrade: `upgrade-image` with `--name java-api-server --tag 1.0.1`. In a second terminal `get-image-upgrade-status` shows the lanes and the shares.',
         'Changed your mind, or something looks wrong: `rollback-image-upgrade` with `--name java-api-server`.',
         'Afterwards `compare-images` says SAME again, and `list-images` shows the new version with the old one as PREVIOUS. Commit `config/images.yaml` to version control.',
         'To drive by hand instead: `start-image-upgrade`, `test-image-candidate`, `shift-image-traffic` (or `set-image-traffic` for one share), `promote-image-upgrade`.',
         'Once, on a test cluster, prove the whole thing with your own mesh: `run-image-upgrade-tests`.'],
        ['list-images', 'get-running-images', 'compare-images', 'set-image-version', 'check-image-upgrade-prerequisites', 'upgrade-image', 'rollback-image-upgrade',
         'get-image-upgrade-status', 'start-image-upgrade', 'test-image-candidate', 'shift-image-traffic', 'set-image-traffic', 'promote-image-upgrade', 'run-image-upgrade-tests'],
        ['compare-images', 'get-image-upgrade-status', 'test-image-candidate', 'check-image-upgrade-prerequisites', 'get-running-images'],
        [('Deploying the tag `latest`.', 'Nobody can say which build `latest` is, and going back to "the latest before" is impossible. Every script here refuses it. Use a fixed tag such as `1.0.1`.'),
         ('Changing a version by hand and forgetting the list.', '`compare-images` shows DIFFERENT. Either roll out what the list says with `upgrade-image`, or record what runs with `set-image-version`.'),
         ('Sending users to a version that was never tested in the cluster.', 'Let `test-image-candidate` pass first. `upgrade-image` does this by itself and stops when a test fails.'),
         ('Splitting requests for an application that keeps a session in the pod.', 'A user would jump between two versions. Use one step: `steps: "100"` in the list (the web applications have it).'),
         ('Removing the new lane by hand while routes still point to it.', 'Requests to the lane would fail. Use `rollback-image-upgrade`: it puts the routes back first, waits, and removes the lane last. It also repairs routes that still name a lane that is gone.'),
         ('Believing a share is moved for callers that are not in the mesh.', 'Only requests that pass an Istio proxy are split. A pod without a sidecar always reaches the main lane. `check-image-upgrade-prerequisites` warns about this.'),
         ('Letting an autoscaler shrink the main lane during a long upgrade.', 'The fast way back then leads to too few pods - or, with KEDA and a minimum of 0, to none; the scripts refuse to send requests to a lane without a Ready pod. Hold the size with `pause-scaled-object` before a long `--hold` and run `resume-scaled-object` afterwards.'),
         ('Upgrading while a GitOps tool heals the routes.', 'The scripts change the weights in the cluster. A tool that keeps VirtualServices equal to a repository (Argo CD, Flux) puts them back by itself, in the middle of the upgrade. Pause its sync for these routes first, or let that tool do the rollout.'),
         ('Making it permanent at once and losing the fast way back.', 'Use `upgrade-image --hold`, watch the new version under real load, and run `promote-image-upgrade` when you are sure.'),
         ('A new version that changes the database so that the old one breaks.', 'Then going back is not safe any more. Change the database in a way both versions can live with, and remove the old columns one release later.')],
        [('The new lane does not become Ready.', 'get-image-upgrade-status'), ('The image cannot be pulled.', 'diagnose-image-pull'), ('A test of the new version fails.', 'test-image-candidate'),
         ('Requests fail with 503 during an upgrade.', 'diagnose-503'), ('You do not know where an interrupted upgrade stands.', 'get-image-upgrade-status'),
         ('Going back stops with exit code 15: the main lane has no Ready pod.', 'scale-deployment'), ('List and cluster disagree.', 'compare-images'), ('A route is not changed.', 'get-virtual-services'), ('Callers inside the mesh still reach only the old version.', 'check-sidecar-injection')],
        ['The image list holds names and versions only - never a password. Registry sign-in stays where it is: in image pull secrets and in your Docker login.',
         'Values from the list are checked before they are used (a version, a number, a path) and are never run as shell code.',
         'The new lane runs under the same service account as the main lane, so Istio sees the same identity and your authorization rules apply to both lanes without change.',
         'Keep the list in version control. Then every version change has an author, a date and a review - and a way back.',
         'Every change script shows the target context and namespace first and has `--dry-run`. Going back after a finished upgrade asks before it starts.',
         'Requests are never sent back to a main lane without a Ready pod unless you say `--force`.',
         'The scripts change only plain routes and only the weights in them. They remove only what they created: the new lane and the route NAME-lanes, both marked with labels. At the end a route has its one destination again, written without a weight; a line `weight: 100` on a single destination is not written back (the meaning is the same).',
         'Use fixed tags, and where your registry allows it, signed or scanned images. A tag can be moved to another build by whoever may push; a digest cannot.'],
        cleanup=['rollback-image-upgrade'],
        cleanup_text='An upgrade tidies up after itself: when it is finished or rolled back, no lane and no extra route is left. To undo an upgrade that is still running, or to return to the previous version afterwards:',
        config=[('IMAGE_LIST_FILE', 'The image list to use. Empty means `config/images.yaml`. Useful when each environment keeps its own list.'),
                ('REGISTRY_HOST', 'Registry that is put in front of image names without a registry.'),
                ('DEMO_NAMESPACE', 'Namespace of entries that say `namespace: DEMO_NAMESPACE`.'),
                ('TEST_POD_NAME', 'Test pod that sends the health and smoke requests.'),
                ('PROMETHEUS_URL', 'Prometheus address for the share of failed requests. Empty means the service proxy of the cluster.'),
                ('DEFAULT_TIMEOUT', 'How long Helm waits for the pods of a lane to become Ready.')],
        links=['https://istio.io/latest/docs/tasks/traffic-management/traffic-shifting/', 'https://istio.io/latest/docs/concepts/traffic-management/',
               'https://istio.io/latest/docs/reference/config/networking/virtual-service/', 'https://istio.io/latest/docs/ops/configuration/traffic-management/protocol-selection/',
               'https://kubernetes.io/docs/concepts/workloads/controllers/deployment/', 'https://kubernetes.io/docs/tasks/run-application/configure-pdb/',
               'https://helm.sh/docs/helm/helm_upgrade/'],
        grocery=['The store wants new till software. It does not switch every till at once.',
                 'It opens **one extra checkout lane** with the new software, right next to the old lanes. First a staff member takes a basket through it. Then the person at the entrance sends one of ten customers there, then half, then all - and the manager watches after every change.',
                 'If the new till misbehaves, everybody is sent back to the old lanes. They never closed, so nobody waits. Only when the new lane has proven itself are the other tills updated and the extra lane closed.',
                 'And the **stock book** in the office has one line for the till software: the version in use, and the one before.'],
        school=['The school wants to use a new edition of a textbook. It does not hand it to every class at once.',
                'It sets up **one extra classroom** with the new edition. First a teacher works through a lesson alone. Then one of ten pupils is sent to that room, then half, then all - and the head teacher looks in after every change.',
                'If the new edition has mistakes, the pupils go back to the rooms with the old books. Those rooms were never cleared. Only when the new edition has proven itself do all rooms get it.',
                'And the **book list** in the office has one line per subject: the edition in use, and the one before.'])
