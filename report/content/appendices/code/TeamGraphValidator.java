    public List<Diagnostic> validate(ArchitectureDocument document) {
        List<Diagnostic> issues = new ArrayList<>();

        Map<EntityId, TeamNode> nodes = new LinkedHashMap<>();
        Map<EntityId, TeamNode> known = new LinkedHashMap<>();
        collectNodes(document.teamNodes(), nodes, known, issues);
        checkNodeLimit(nodes.size(), issues);
        checkSkillFiles(nodes.values(), issues);
        checkNodeReferences(nodes.values(), known, document.project().humanRoles(), issues);
        checkRegistryReferences(nodes.values(), document.project().registry(), issues);
        checkEdges(document.teamEdges(), known, issues);

        issues.sort(Diagnostic.CANONICAL_ORDER);
        return List.copyOf(issues);
    }

    private static void collectNodes(List<TeamNode> teamNodes, Map<EntityId, TeamNode> nodes,
            Map<EntityId, TeamNode> known, List<Diagnostic> issues) {
        for (TeamNode node : teamNodes) {
            if (nodes.putIfAbsent(node.id(), node) != null) {
                issues.add(Diagnostic.error(DiagnosticCode.I1_DUPLICATE_IDENTIFIER, node.id(),
                        "Идентификатор элемента команды повторяется."));
            }
            known.putIfAbsent(node.id(), node);
        }
    }

    private static void checkNodeLimit(int size, List<Diagnostic> issues) {
        if (size > NODE_MAX) {
            issues.add(Diagnostic.error(DiagnosticCode.TEAM_NODE_LIMIT, null,
                    "Командный граф содержит " + size + " узлов; допустимо не более " + NODE_MAX + "."));
        }
    }

    private static void checkSkillFiles(Iterable<TeamNode> nodes, List<Diagnostic> issues) {
        for (TeamNode node : nodes) {
            if (node.type() == TeamNode.Type.SKILL && node.files().size() > SkillFileMeta.COUNT_MAX) {
                issues.add(Diagnostic.error(DiagnosticCode.SKILL_FILE_LIMIT, node.id(),
                        "Навык «" + node.title() + "» содержит " + node.files().size()
                                + " дополнительных файлов; допустимо не более " + SkillFileMeta.COUNT_MAX + "."));
            }
        }
    }

    /** Проверяет ссылки узлов команды на другие элементы (I2). */
    private static void checkNodeReferences(java.util.Collection<TeamNode> nodes, Map<EntityId, TeamNode> known,
            List<HumanRole> humanRoles, List<Diagnostic> issues) {
        Set<EntityId> roleIds = new LinkedHashSet<>();
        for (HumanRole role : humanRoles) {
            roleIds.add(role.id());
        }
        for (TeamNode node : nodes) {
            for (EntityId skillId : node.skillIds()) {
                requireNodeType(known, skillId, TeamNode.Type.SKILL, node.id(), "навык", issues);
            }
            for (EntityId toolId : node.toolIds()) {
                requireNodeType(known, toolId, TeamNode.Type.TOOL, node.id(), "инструмент", issues);
            }
            requireNodeType(known, node.inContractId(), TeamNode.Type.CONTRACT, node.id(), "контракт", issues);
            requireNodeType(known, node.outContractId(), TeamNode.Type.CONTRACT, node.id(), "контракт", issues);
            if (node.roleId() != null && !roleIds.contains(node.roleId())) {
                issues.add(Diagnostic.error(DiagnosticCode.I2_DANGLING_REFERENCE, node.id(),
                        "Узел «" + node.title() + "» ссылается на отсутствующую роль проекта."));
            }
        }
    }

    /**
     * Проверяет ссылки узлов на записи отдельного реестра сущностей проекта (ИН-009; I2): ссылка должна
     * разрешаться в существующую запись реестра того же типа, что и вершина.
     */
    private static void checkRegistryReferences(java.util.Collection<TeamNode> nodes, List<RegistryEntry> registry,
            List<Diagnostic> issues) {
        Map<EntityId, String> types = new LinkedHashMap<>();
        for (RegistryEntry entry : registry) {
            types.put(entry.id(), entry.type());
        }
        for (TeamNode node : nodes) {
            if (node.registryId() == null) {
                continue;
            }
            String entryType = types.get(node.registryId());
            if (entryType == null) {
                issues.add(Diagnostic.error(DiagnosticCode.I2_DANGLING_REFERENCE, node.id(),
                        "Узел «" + node.title() + "» ссылается на отсутствующую запись реестра проекта."));
            } else if (!entryType.equals(node.type().wireName())) {
                issues.add(Diagnostic.error(DiagnosticCode.I2_DANGLING_REFERENCE, node.id(),
                        "Узел «" + node.title() + "» ссылается на запись реестра другого типа."));
            }
        }
    }

    private static void checkEdges(List<TeamEdge> edges, Map<EntityId, TeamNode> known, List<Diagnostic> issues) {
        Set<String> seen = new LinkedHashSet<>();
        for (TeamEdge edge : edges) {
            TeamNode source = known.get(edge.source());
            TeamNode target = known.get(edge.target());
            if (source == null || target == null) {
                issues.add(Diagnostic.error(DiagnosticCode.I2_DANGLING_REFERENCE, edge.id(),
                        "Связь ссылается на отсутствующий элемент команды."));
                continue;
            }
            if (!DeltaRelation.allowsTeamEdge(edge.type(), source.type(), target.type())) {
                issues.add(Diagnostic.error(DiagnosticCode.I3_INVALID_EDGE_SIDES, edge.id(),
                        "Связь типа «" + edge.type().wireName() + "» недопустима между элементами «"
                                + source.type().wireName() + "» и «" + target.type().wireName() + "»."));
            }
            if (!seen.add(edge.type().wireName() + "|" + edge.source().asString() + "|" + edge.target().asString())) {
                issues.add(Diagnostic.error(DiagnosticCode.I5_DUPLICATE_EDGE, edge.id(),
                        "Связь с такими сторонами и типом уже существует."));
            }
            requireNodeType(known, edge.outContractId(), TeamNode.Type.CONTRACT, edge.id(), "контракт", issues);
            requireNodeType(known, edge.inContractId(), TeamNode.Type.CONTRACT, edge.id(), "контракт", issues);
        }
    }

    private static void requireNodeType(Map<EntityId, TeamNode> known, EntityId reference, TeamNode.Type type,
            EntityId owner, String what, List<Diagnostic> issues) {
        if (reference == null) {
            return;
        }
        TeamNode referenced = known.get(reference);
        if (referenced == null || referenced.type() != type) {
            issues.add(Diagnostic.error(DiagnosticCode.I2_DANGLING_REFERENCE, owner,
                    "Ссылка на " + what + " не разрешается в существующий элемент."));
        }
    }
