    private void checkProcesses(ValidationTarget target, List<Diagnostic> diagnostics) {
        for (ProcessGraph process : target.processes()) {
            List<ProcessNode> nodes = process.nodes();
            Map<EntityId, List<Transition>> outEdges = new LinkedHashMap<>();
            Map<EntityId, List<Transition>> inEdges = new LinkedHashMap<>();
            Map<EntityId, List<EntityId>> adjacency = new LinkedHashMap<>();
            for (ProcessNode node : nodes) {
                outEdges.put(node.id(), new ArrayList<>());
                inEdges.put(node.id(), new ArrayList<>());
                adjacency.put(node.id(), new ArrayList<>());
            }
            for (Transition transition : process.transitions()) {
                if (adjacency.containsKey(transition.source()) && adjacency.containsKey(transition.target())) {
                    adjacency.get(transition.source()).add(transition.target());
                    outEdges.get(transition.source()).add(transition);
                    inEdges.get(transition.target()).add(transition);
                }
            }

            List<ProcessNode> starts = nodes.stream()
                    .filter(node -> node.type() == ProcessNode.Type.START).toList();
            List<ProcessNode> finishes = nodes.stream()
                    .filter(node -> node.type() == ProcessNode.Type.FINISH).toList();

            if (starts.isEmpty()) {
                diagnostics.add(Diagnostic.error(DiagnosticCode.I4_MISSING_START, process.id(),
                        "Процесс «" + process.title() + "» не содержит вершины start"));
            } else if (starts.size() > 1) {
                diagnostics.add(Diagnostic.error(DiagnosticCode.I4_MULTIPLE_START, process.id(),
                        "Процесс «" + process.title() + "» содержит более одной вершины start"));
            }
            if (finishes.isEmpty()) {
                diagnostics.add(Diagnostic.error(DiagnosticCode.I4_MISSING_FINISH, process.id(),
                        "Процесс «" + process.title() + "» не содержит вершины finish"));
            }

            if (starts.size() == 1) {
                Set<EntityId> reachable = reachableFrom(starts.get(0).id(), adjacency);
                for (ProcessNode node : nodes) {
                    if (!reachable.contains(node.id())) {
                        diagnostics.add(Diagnostic.error(DiagnosticCode.I4_UNREACHABLE_NODE, node.id(),
                                "Вершина процесса недостижима из start"));
                    }
                }
                Map<EntityId, List<EntityId>> reverse = reverse(adjacency);
                Set<EntityId> canReachFinish = new LinkedHashSet<>();
                for (ProcessNode finish : finishes) {
                    canReachFinish.addAll(reachableFrom(finish.id(), reverse));
                }
                for (ProcessNode node : nodes) {
                    if (!canReachFinish.contains(node.id())) {
                        diagnostics.add(Diagnostic.error(
                                DiagnosticCode.I4_NODE_WITHOUT_PATH_TO_FINISH, node.id(),
                                "Из вершины процесса нет пути в finish"));
                    }
                }
            }

            for (ProcessNode node : nodes) {
                int incoming = inEdges.get(node.id()).size();
                int outgoing = outEdges.get(node.id()).size();
                switch (node.type()) {
                    case START -> {
                        if (incoming != 0 || outgoing != 1) {
                            diagnostics.add(Diagnostic.error(DiagnosticCode.I4_START_DEGREE, node.id(),
                                    "start должен иметь 0 входящих и ровно 1 исходящую дугу"));
                        }
                    }
                    case FINISH -> {
                        if (incoming < 1 || outgoing != 0) {
                            diagnostics.add(Diagnostic.error(DiagnosticCode.I4_FINISH_DEGREE, node.id(),
                                    "finish должен иметь не менее 1 входящей и 0 исходящих дуг"));
                        }
                    }
                    case FORK -> {
                        if (outgoing < 2) {
                            diagnostics.add(Diagnostic.error(DiagnosticCode.I4_FORK_DEGREE, node.id(),
                                    "fork должен иметь не менее двух исходящих дуг"));
                        }
                    }
                    case JOIN -> {
                        if (incoming < 2) {
                            diagnostics.add(Diagnostic.error(DiagnosticCode.I4_JOIN_DEGREE, node.id(),
                                    "join должен иметь не менее двух входящих дуг"));
                        }
                    }
                    case CONDITION -> {
                        List<String> labels = outEdges.get(node.id()).stream()
                                .map(Transition::label).toList();
                        boolean distinctLabels = labels.stream().filter(Objects::nonNull).distinct().count()
                                == labels.size();
                        if (outgoing < 2 || !distinctLabels) {
                            diagnostics.add(Diagnostic.error(DiagnosticCode.I4_CONDITION_BRANCHES, node.id(),
                                    "condition должен иметь не менее двух исходящих с различающимися метками"));
                        }
                    }
                    case GATE -> {
                        List<String> labels = outEdges.get(node.id()).stream()
                                .map(Transition::label).toList();
                        boolean distinctLabels = labels.stream().filter(Objects::nonNull).distinct().count()
                                == labels.size();
                        if (outgoing < 2 || !distinctLabels) {
                            diagnostics.add(Diagnostic.error(DiagnosticCode.I4_GATE_BRANCHES, node.id(),
                                    "gate должен иметь не менее двух исходящих с различающимися метками"));
                        }
                    }
                    default -> {
                        // для остальных типов вершин дополнительные ограничения степеней не заданы
                    }
                }
            }
        }
    }

    private static Set<EntityId> reachableFrom(EntityId start, Map<EntityId, List<EntityId>> adjacency) {
        Set<EntityId> visited = new LinkedHashSet<>();
        if (!adjacency.containsKey(start)) {
            return visited;
        }
        Deque<EntityId> queue = new ArrayDeque<>();
        visited.add(start);
        queue.add(start);
        while (!queue.isEmpty()) {
            EntityId current = queue.poll();
            for (EntityId next : adjacency.getOrDefault(current, List.of())) {
                if (visited.add(next)) {
                    queue.add(next);
                }
            }
        }
        return visited;
    }

    private static Map<EntityId, List<EntityId>> reverse(Map<EntityId, List<EntityId>> adjacency) {
        Map<EntityId, List<EntityId>> reversed = new LinkedHashMap<>();
        adjacency.keySet().forEach(id -> reversed.put(id, new ArrayList<>()));
        adjacency.forEach((from, targets) ->
                targets.forEach(to -> reversed.computeIfAbsent(to, key -> new ArrayList<>()).add(from)));
        return reversed;
    }
