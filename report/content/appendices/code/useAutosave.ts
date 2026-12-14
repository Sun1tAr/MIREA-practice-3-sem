export function useAutosave<T>({
  initialDraft,
  initialRevision,
  save,
  isConflict,
  canSave,
  delay = DEFAULT_AUTOSAVE_DELAY_MS,
}: UseAutosaveOptions<T>): AutosaveController<T> {
  const [draft, setDraft] = useState<T>(initialDraft)
  const [revision, setRevision] = useState<number>(initialRevision)
  const [state, setState] = useState<SaveState>('saved')
  const [error, setError] = useState<unknown>(null)

  const draftRef = useRef<T>(initialDraft)
  const revisionRef = useRef<number>(initialRevision)
  // Номер изменения черновика и номер последнего успешно сохранённого изменения: равны — сохранять нечего.
  const changeSeqRef = useRef(0)
  const savedSeqRef = useRef(0)
  const timerRef = useRef<ReturnType<typeof setTimeout> | null>(null)
  // Цепочка сохранений: следующее стартует после завершения предыдущего (сериализация).
  const chainRef = useRef<Promise<unknown>>(Promise.resolve())
  const mountedRef = useRef(true)
  const saveRef = useRef(save)
  const isConflictRef = useRef(isConflict)
  const canSaveRef = useRef(canSave ?? (() => true))
  const scheduleRef = useRef<() => void>(() => {})
  const runRef = useRef<(force: boolean) => Promise<SaveOutcome>>(() =>
    Promise.resolve({ ok: true, error: null }),
  )

  saveRef.current = save
  isConflictRef.current = isConflict
  canSaveRef.current = canSave ?? (() => true)

  useEffect(
    () => () => {
      mountedRef.current = false
      if (timerRef.current !== null) {
        clearTimeout(timerRef.current)
        timerRef.current = null
      }
    },
    [],
  )

  const clearTimer = useCallback(() => {
    if (timerRef.current !== null) {
      clearTimeout(timerRef.current)
      timerRef.current = null
    }
  }, [])

  /** Одна попытка сохранения: читает актуальные черновик и ревизию в момент выполнения. */
  const runTask = useCallback(async (force: boolean): Promise<SaveOutcome> => {
    // Нет изменений с последнего успешного сохранения — сохранять нечего (устраняет лишние ревизии).
    if (changeSeqRef.current === savedSeqRef.current) {
      return { ok: true, error: null }
    }
    // Незавершённый черновик автосохранением не отправляем: серверный guard отклонил бы его (422),
    // а пользователь увидел бы ложную глобальную ошибку. Черновик остаётся локальным; ручное
    // сохранение (force) предикат не ограничивает и выполняется немедленно (КП-010, КП-011).
    if (!force && !canSaveRef.current(draftRef.current)) {
      if (mountedRef.current) {
        setState('dirty')
      }
      return { ok: true, error: null }
    }

    const seqAtStart = changeSeqRef.current
    const draftAtStart = draftRef.current
    const revisionAtStart = revisionRef.current
    if (mountedRef.current) {
      setState('saving')
      setError(null)
    }

    try {
      const result = await saveRef.current(draftAtStart, revisionAtStart)
      if (!mountedRef.current) {
        return { ok: true, error: null }
      }
      // Устаревший ответ не перезаписывает более новую ревизию (ТР-012, ADR-004).
      if (result.revision <= revisionRef.current) {
        return { ok: true, error: null }
      }
      revisionRef.current = result.revision
      savedSeqRef.current = seqAtStart
      setRevision(result.revision)
      if (changeSeqRef.current === seqAtStart) {
        setState('saved')
      } else {
        // Изменения во время сохранения — сохранить снова.
        setState('dirty')
        scheduleRef.current()
      }
      return { ok: true, error: null }
    } catch (caught) {
      if (!mountedRef.current) {
        return { ok: false, error: caught }
      }
      setError(caught)
      setState(isConflictRef.current?.(caught) === true ? 'conflict' : 'error')
      return { ok: false, error: caught }
    }
  }, [])

  /** Ставит сохранение в цепочку: сохранения выполняются по одному в порядке вызова. */
  const runSave = useCallback((force: boolean): Promise<SaveOutcome> => {
    const run = chainRef.current.then(
      () => runTask(force),
      () => runTask(force),
    )
    chainRef.current = run.then(
      () => undefined,
      () => undefined,
    )
    return run
  }, [runTask])

  const schedule = useCallback(() => {
    clearTimer()
    timerRef.current = setTimeout(() => {
      timerRef.current = null
      void runRef.current(false)
    }, delay)
  }, [clearTimer, delay])

  runRef.current = runSave
  scheduleRef.current = schedule

  const update = useCallback((next: T) => {
    draftRef.current = next
    changeSeqRef.current += 1
    setDraft(next)
    setError(null)
    setState('dirty')
    if (canSaveRef.current(next)) {
      scheduleRef.current()
    } else {
      // Незавершённый черновик автосохранением не отправляем: ждём заполнения обязательных полей.
      clearTimer()
    }
  }, [clearTimer])

  const saveNow = useCallback(async (): Promise<SaveOutcome> => {
    clearTimer()
    return runRef.current(true)
  }, [clearTimer])

  const hasUnsavedChanges = state === 'dirty' || state === 'error' || state === 'conflict'

  return { draft, revision, state, error, hasUnsavedChanges, update, saveNow }
}
