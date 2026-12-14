    @Transactional
    public VersionDto.Response save(UUID versionId, SaveInput input) {
        Version version = versions.findById(versionId)
                .orElseThrow(() -> new NotFoundException("Версия не найдена."));
        SaveInput request = validate(input);
        List<VersionDto.SensitiveParameter> parameters = request.sensitiveParameters() == null
                ? List.of()
                : request.sensitiveParameters();

        guardDocument(version, request.body());
        checkSecrets(parameters);

        RevisionDecision decision = revisionService.decide(
                Revision.of(version.getRevision()), Revision.of(request.revision()));
        if (!decision.accept()) {
            throw new RevisionConflictException(
                    "Конфликт ревизии: версия изменена. Загрузите актуальную версию и повторите сохранение.");
        }

        apply(version, request, parameters, decision.nextRevision());
        return VersionDto.Response.from(versions.saveAndFlush(version));
    }

    // --- проверки запроса ---

    private SaveInput validate(SaveInput input) {
        if (input == null || input.revision() == null) {
            throw new ValidationException("Ревизия обязательна для сохранения версии.");
        }
        if (input.revision() < 0) {
            throw new ValidationException("Ревизия не может быть отрицательной.");
        }
        if (input.title() != null && input.title().trim().length() > MAX_TITLE_LENGTH) {
            throw new ValidationException("Заголовок версии: до 120 символов.");
        }
        JsonNode body = input.body();
        if (body == null || !body.isObject()) {
            throw new ValidationException("Тело версии обязательно.");
        }
        JsonNode format = body.get("format");
        if (format == null || !format.isString() || !modelService.format().equals(format.asString())) {
            throw new ValidationException("Тело версии должно содержать формат " + modelService.format() + ".");
        }
        if (input.sensitiveParameters() != null) {
            for (VersionDto.SensitiveParameter parameter : input.sensitiveParameters()) {
                validateParameter(parameter);
            }
        }
        return input;
    }

    private static void validateParameter(VersionDto.SensitiveParameter parameter) {
        if (parameter == null || parameter.key() == null || parameter.key().isBlank()) {
            throw new ValidationException("Ключ чувствительного параметра обязателен.");
        }
        if (parameter.key().length() > MAX_PARAMETER_KEY_LENGTH) {
            throw new ValidationException("Ключ чувствительного параметра: до 255 символов.");
        }
        if (parameter.value() == null) {
            throw new ValidationException("Значение чувствительного параметра обязательно.");
        }
        if (parameter.value().length() > MAX_PARAMETER_VALUE_LENGTH) {
            throw new ValidationException("Значение чувствительного параметра: до 1024 символов.");
        }
    }

    // --- guard тела версии: граф, процессы, связи, схема и секреты хранилищ (ЗД-111, ЗД-116) ---

    /**
     * Guard тела версии до записи (архитектурные правила §4.2, §4.3; ADR-002, ADR-003, ADR-004;
     * ТР-012…ТР-021). Проверяет командный граф ({@link ModelService#validateTeamGraph}), процессы
     * ({@link ModelService#validateProcesses}), межграфовые связи ({@link ModelService#validateCrossLinks}),
     * синтаксис схем контрактов ({@link ModelService#validateContractSchema}) и ссылку на секрет
     * хранилищ. Нарушение — 422 {@code VALIDATION_ERROR} с пояснением; тело с висячими
     * {@code crossLinks} отклоняется с перечнем зависимостей {@code dependencies[]} — удаление
     * используемого элемента команды невозможно без снятия назначений (ТР-021; ADR-003).
     * Литеральное значение {@code secretRef} — 422 {@code SECRET_VALUE_FORBIDDEN} без раскрытия
     * содержимого.
     */
    private void guardDocument(Version version, JsonNode body) {
        ArchitectureDocument document = readDocument(version, body);
        List<Diagnostic> diagnostics = new ArrayList<>();

        diagnostics.addAll(modelService.validateTeamGraph(document));
        diagnostics.addAll(modelService.validateProcesses(document));
        diagnostics.addAll(modelService.validateCrossLinks(document));

        for (TeamNode node : document.teamNodes()) {
            if (node.type() == TeamNode.Type.CONTRACT && node.schema() != null) {
                ContractSchemaValidator.Result result = modelService.validateContractSchema(node.schema());
                if (!result.ok()) {
                    diagnostics.add(Diagnostic.error(DiagnosticCode.CONTRACT_SCHEMA_SYNTAX, node.id(),
                            result.message()));
                }
            }
            if (node.type() == TeamNode.Type.STORAGE && node.secretRef() != null
                    && SecretReference.isLiteralSecret(node.secretRef())) {
                throw new SecretForbiddenException(SecretVerdict.FORBIDDEN_MESSAGE);
            }
        }

        if (!diagnostics.isEmpty()) {
            diagnostics.sort(Diagnostic.CANONICAL_ORDER);
            List<String> messages = diagnostics.stream().map(Diagnostic::message).toList();
            throw new GraphValidationException(
                    "Тело версии содержит нарушения: " + String.join(" ", messages),
                    danglingCrossLinkDependencies(document));
        }
    }
