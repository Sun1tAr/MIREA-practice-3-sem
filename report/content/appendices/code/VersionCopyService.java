    public ArchitectureDocument copy(ArchitectureDocument source) {
        Objects.requireNonNull(source, "source");
        Map<EntityId, EntityId> mapping = buildIdentifierMapping(source);
        UnaryOperator<EntityId> remap = id -> id == null ? null : mapping.getOrDefault(id, id);

        ArchitectureDocument.ProjectHeader project = source.project();
        ArchitectureDocument.ArchitectureHeader architecture = source.architecture();
        ArchitectureDocument.VersionHeader version = new ArchitectureDocument.VersionHeader(
                remap.apply(source.version().id()), source.version().title(), source.version().id(), 0);

        List<TeamNode> teamNodes = new ArrayList<>();
        for (TeamNode node : source.teamNodes()) {
            teamNodes.add(new TeamNode(remap.apply(node.id()), node.type(), node.title(),
                    remap.apply(node.roleId()), node.registryId(), node.mode(), node.storageType(),
                    node.permissions(), node.visual(), node.role(), node.instruction(),
                    remapAll(node.skillIds(), remap), remapAll(node.toolIds(), remap),
                    remap.apply(node.inContractId()), remap.apply(node.outContractId()),
                    node.description(), node.secretRef(), node.schema(), node.files(),
                    node.action(), node.resourceTemplate(), node.configParams()));
        }

        List<TeamEdge> teamEdges = new ArrayList<>();
        for (TeamEdge edge : source.teamEdges()) {
            teamEdges.add(new TeamEdge(remap.apply(edge.id()), edge.type(), remap.apply(edge.source()),
                    remap.apply(edge.target()), remap.apply(edge.outContractId()),
                    remap.apply(edge.inContractId())));
        }

        List<ArchitectureDocument.ProcessSnapshot> processes = new ArrayList<>();
        for (ArchitectureDocument.ProcessSnapshot process : source.processes()) {
            processes.add(new ArchitectureDocument.ProcessSnapshot(remap.apply(process.id()),
                    process.title(), process.description(), process.trigger(), process.triggerParams(),
                    process.createdAt(), process.updatedAt(),
                    copyProcessNodes(process.nodes(), remap),
                    copyTransitions(process.transitions(), remap)));
        }

        List<CrossLink> crossLinks = new ArrayList<>();
        for (CrossLink link : source.crossLinks()) {
            crossLinks.add(new CrossLink(remap.apply(link.processId()), remap.apply(link.nodeId()),
                    remap.apply(link.elementId()), link.type()));
        }

        List<ExtensionEntry> extensions = new ArrayList<>();
        for (ExtensionEntry extension : source.extensions()) {
            extensions.add(new ExtensionEntry(extension.moduleId(), extension.moduleVersion(),
                    extension.schemaVersion(),
                    extension.targetIds().stream().map(remap).toList(),
                    deepCopyPayload(extension.payload())));
        }

        return new ArchitectureDocument(source.formatVersion(), project, architecture, version,
                teamNodes, teamEdges, processes, crossLinks, extensions, null);
    }

    private static Map<EntityId, EntityId> buildIdentifierMapping(ArchitectureDocument source) {
        Map<EntityId, EntityId> mapping = new LinkedHashMap<>();
        mapping.put(source.version().id(), EntityId.random());
        for (TeamNode node : source.teamNodes()) {
            mapping.put(node.id(), EntityId.random());
        }
        for (TeamEdge edge : source.teamEdges()) {
            mapping.put(edge.id(), EntityId.random());
        }
        for (ArchitectureDocument.ProcessSnapshot process : source.processes()) {
            mapping.put(process.id(), EntityId.random());
            for (ProcessNode node : process.nodes()) {
                mapping.put(node.id(), EntityId.random());
            }
            for (Transition transition : process.transitions()) {
                mapping.put(transition.id(), EntityId.random());
            }
        }
        return mapping;
    }

    /** Ремаппит список внутренних ссылок через отображение «старый id → новый id». */
    private static List<EntityId> remapAll(List<EntityId> ids, UnaryOperator<EntityId> remap) {
        List<EntityId> remapped = new ArrayList<>(ids.size());
        for (EntityId id : ids) {
            remapped.add(remap.apply(id));
        }
        return remapped;
    }

    private static List<ProcessNode> copyProcessNodes(
            List<ProcessNode> nodes, UnaryOperator<EntityId> remap) {
        List<ProcessNode> copies = new ArrayList<>(nodes.size());
        for (ProcessNode node : nodes) {
            copies.add(new ProcessNode(remap.apply(node.id()), node.type(), node.title(), node.description(),
                    node.conditionText(), node.formalExpression(), node.checks(), node.instruction(),
                    node.visual()));
        }
        return copies;
    }

    private static List<Transition> copyTransitions(
            List<Transition> transitions, UnaryOperator<EntityId> remap) {
        List<Transition> copies = new ArrayList<>(transitions.size());
        for (Transition transition : transitions) {
            copies.add(new Transition(remap.apply(transition.id()), remap.apply(transition.source()),
                    remap.apply(transition.target()), transition.label()));
        }
        return copies;
    }

    /** Структурная копия нагрузки без интерпретации: значения переносятся как есть, контейнеры — копией. */
    private static Map<String, Object> deepCopyPayload(Map<String, Object> payload) {
        Map<String, Object> copy = new LinkedHashMap<>();
        if (payload != null) {
            for (Map.Entry<String, Object> entry : payload.entrySet()) {
                copy.put(entry.getKey(), deepCopyValue(entry.getValue()));
            }
        }
        return copy;
    }

    private static Object deepCopyValue(Object value) {
        if (value instanceof Map<?, ?> map) {
            Map<Object, Object> copy = new LinkedHashMap<>();
            for (Map.Entry<?, ?> entry : map.entrySet()) {
                copy.put(entry.getKey(), deepCopyValue(entry.getValue()));
            }
            return copy;
        }
        if (value instanceof List<?> list) {
            List<Object> copy = new ArrayList<>(list.size());
            for (Object item : list) {
                copy.add(deepCopyValue(item));
            }
            return copy;
        }
        return value;
    }
