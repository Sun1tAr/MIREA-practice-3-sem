    public List<Diagnostic> validate(List<CrossLink> crossLinks,
            List<ArchitectureDocument.ProcessSnapshot> processes, List<TeamNode> teamNodes) {
        Objects.requireNonNull(crossLinks, "crossLinks");
        Objects.requireNonNull(processes, "processes");
        Objects.requireNonNull(teamNodes, "teamNodes");

        Map<EntityId, Map<EntityId, ProcessNode>> processNodes = new LinkedHashMap<>();
        for (ArchitectureDocument.ProcessSnapshot process : processes) {
            Map<EntityId, ProcessNode> nodes = new LinkedHashMap<>();
            for (ProcessNode node : process.nodes()) {
                nodes.putIfAbsent(node.id(), node);
            }
            processNodes.putIfAbsent(process.id(), nodes);
        }
        Map<EntityId, TeamNode> elements = new LinkedHashMap<>();
        for (TeamNode node : teamNodes) {
            elements.putIfAbsent(node.id(), node);
        }

        List<Diagnostic> issues = new ArrayList<>();
        Set<String> seen = new LinkedHashSet<>();
        for (CrossLink link : crossLinks) {
            checkSource(link, processNodes, issues);
            checkElement(link, elements, issues);
            String key = link.processId().asString() + "|" + link.nodeId().asString() + "|"
                    + link.elementId().asString() + "|" + link.type().wireName();
            if (!seen.add(key)) {
                issues.add(Diagnostic.error(DiagnosticCode.I5_DUPLICATE_EDGE, link.nodeId(),
                        "Связь с такими сторонами и типом уже существует."));
            }
        }
        issues.sort(Diagnostic.CANONICAL_ORDER);
        return List.copyOf(issues);
    }

    /** Источник назначения: процесс существует, узел принадлежит ему и является этапом. */
    private static void checkSource(CrossLink link, Map<EntityId, Map<EntityId, ProcessNode>> processNodes,
            List<Diagnostic> issues) {
        Map<EntityId, ProcessNode> nodes = processNodes.get(link.processId());
        if (nodes == null) {
            issues.add(Diagnostic.error(DiagnosticCode.I2_DANGLING_REFERENCE, link.nodeId(),
                    "Связь ссылается на отсутствующий процесс."));
            return;
        }
        ProcessNode node = nodes.get(link.nodeId());
        if (node == null) {
            issues.add(Diagnostic.error(DiagnosticCode.I2_DANGLING_REFERENCE, link.nodeId(),
                    "Связь ссылается на узел, отсутствующий в процессе."));
            return;
        }
        if (node.type() != ProcessNode.Type.TASK && node.type() != ProcessNode.Type.PARALLEL_TASK
                && node.type() != ProcessNode.Type.FORK && node.type() != ProcessNode.Type.JOIN) {
            issues.add(Diagnostic.error(DiagnosticCode.I3_INVALID_EDGE_SIDES, link.nodeId(),
                    "Назначения допустимы только у узлов «Этап», «Параллельный этап», «Разделение потока» "
                            + "и «Объединение потока»."));
        }
    }

    /** Получатель назначения: элемент команды существует, его тип допустим стороной связи по δ_Λ. */
    private static void checkElement(CrossLink link, Map<EntityId, TeamNode> elements, List<Diagnostic> issues) {
        TeamNode element = elements.get(link.elementId());
        if (element == null) {
            issues.add(Diagnostic.error(DiagnosticCode.I2_DANGLING_REFERENCE, link.elementId(),
                    "Связь ссылается на отсутствующий элемент команды."));
            return;
        }
        if (!DeltaRelation.allowsCrossLink(link.type(), element.type())) {
            issues.add(Diagnostic.error(DiagnosticCode.I3_INVALID_EDGE_SIDES, link.elementId(),
                    sideMessage(link.type())));
        }
    }

    /** Пояснение допустимой стороны — словами интерфейса, без системных значений перечисления. */
    private static String sideMessage(CrossLink.Type type) {
        return switch (type) {
            case EXECUTOR -> "Исполнителем может быть агент или роль человека.";
            case RESOURCE -> "Ресурсом может быть навык, инструмент или хранилище.";
            case INPUT_CONTRACT -> "Связь «Входной контракт» допустима только с контрактом.";
            case OUTPUT_CONTRACT -> "Связь «Выходной контракт» допустима только с контрактом.";
        };
