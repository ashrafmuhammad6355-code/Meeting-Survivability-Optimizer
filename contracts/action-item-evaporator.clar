;; title: action-item-evaporator
;; version: 1.0.0
;; summary: Tracks how decisions dissolve upon leaving the call
;; description: Monitors action item creation, completion, and evaporation rates
;; to provide accountability metrics and decision persistence analysis

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-unauthorized (err u202))
(define-constant err-invalid-status (err u203))
(define-constant err-already-exists (err u204))
(define-constant err-invalid-priority (err u205))
(define-constant err-invalid-deadline (err u206))
(define-constant err-no-items (err u207))
(define-constant err-invalid-item-id (err u208))

(define-constant status-pending u0)
(define-constant status-in-progress u1)
(define-constant status-completed u2)
(define-constant status-evaporated u3)
(define-constant status-abandoned u4)

(define-constant priority-low u1)
(define-constant priority-medium u2)
(define-constant priority-high u3)
(define-constant priority-critical u4)

;; data vars
(define-data-var total-action-items uint u0)
(define-data-var completed-items uint u0)
(define-data-var evaporated-items uint u0)
(define-data-var abandoned-items uint u0)
(define-data-var in-progress-items uint u0)

;; data maps
(define-map action-items
  { item-id: uint }
  {
    creator: principal,
    assignee: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    priority: uint,
    status: uint,
    created-at: uint,
    deadline: uint,
    completed-at: (optional uint),
    evaporated-at: (optional uint),
    meeting-reference: uint,
    days-to-evaporate: (optional uint)
  }
)

(define-map user-statistics
  { user: principal }
  {
    total-created: uint,
    total-assigned: uint,
    completed: uint,
    evaporated: uint,
    abandoned: uint,
    completion-rate: uint,
    evaporation-rate: uint
  }
)

(define-map meeting-action-items
  { meeting-id: uint }
  {
    total-items: uint,
    completed: uint,
    evaporated: uint,
    pending: uint,
    persistence-score: uint
  }
)

(define-map item-timeline
  { item-id: uint, event-index: uint }
  {
    event-type: (string-ascii 20),
    timestamp: uint,
    actor: principal,
    notes: (string-ascii 200)
  }
)

;; private functions
(define-private (update-user-stats (user principal) (stat-type (string-ascii 20)))
  (let (
    (current-stats (default-to
      { total-created: u0, total-assigned: u0, completed: u0, evaporated: u0,
        abandoned: u0, completion-rate: u0, evaporation-rate: u0 }
      (map-get? user-statistics { user: user })
    ))
  )
    (if (is-eq stat-type "created")
      (map-set user-statistics { user: user }
        (merge current-stats { total-created: (+ (get total-created current-stats) u1) }))
      (if (is-eq stat-type "completed")
        (let (
          (new-completed (+ (get completed current-stats) u1))
          (total (get total-assigned current-stats))
        )
          (map-set user-statistics { user: user }
            (merge current-stats {
              completed: new-completed,
              completion-rate: (if (> total u0) (/ (* new-completed u100) total) u0)
            }))
        )
        (if (is-eq stat-type "evaporated")
          (let (
            (new-evaporated (+ (get evaporated current-stats) u1))
            (total (get total-assigned current-stats))
          )
            (map-set user-statistics { user: user }
              (merge current-stats {
                evaporated: new-evaporated,
                evaporation-rate: (if (> total u0) (/ (* new-evaporated u100) total) u0)
              }))
          )
          (if (is-eq stat-type "assigned")
            (map-set user-statistics { user: user }
              (merge current-stats { total-assigned: (+ (get total-assigned current-stats) u1) }))
            (map-set user-statistics { user: user }
              (merge current-stats { abandoned: (+ (get abandoned current-stats) u1) }))
          )
        )
      )
    )
  )
)

(define-private (calculate-days-elapsed (start-block uint) (end-block uint))
  (let ((block-diff (- end-block start-block)))
    (/ block-diff u144)
  )
)

(define-private (update-meeting-stats (meeting-id uint) (stat-type (string-ascii 20)))
  (let (
    (current (default-to
      { total-items: u0, completed: u0, evaporated: u0, pending: u0, persistence-score: u0 }
      (map-get? meeting-action-items { meeting-id: meeting-id })
    ))
  )
    (if (is-eq stat-type "completed")
      (let (
        (new-completed (+ (get completed current) u1))
        (new-pending (- (get pending current) u1))
        (total (get total-items current))
      )
        (map-set meeting-action-items { meeting-id: meeting-id }
          (merge current {
            completed: new-completed,
            pending: new-pending,
            persistence-score: (if (> total u0) (/ (* new-completed u100) total) u0)
          }))
      )
      (if (is-eq stat-type "evaporated")
        (let (
          (new-evaporated (+ (get evaporated current) u1))
          (new-pending (- (get pending current) u1))
        )
          (map-set meeting-action-items { meeting-id: meeting-id }
            (merge current {
              evaporated: new-evaporated,
              pending: new-pending
            }))
        )
        true
      )
    )
  )
)

;; public functions
(define-public (create-action-item
    (item-id uint)
    (assignee principal)
    (title (string-ascii 100))
    (description (string-ascii 500))
    (priority uint)
    (deadline uint)
    (meeting-reference uint)
  )
  (begin
    (asserts! (is-none (map-get? action-items { item-id: item-id })) err-already-exists)
    (asserts! (and (>= priority priority-low) (<= priority priority-critical)) err-invalid-priority)
    (asserts! (> deadline stacks-block-height) err-invalid-deadline)
    
    (map-set action-items
      { item-id: item-id }
      {
        creator: tx-sender,
        assignee: assignee,
        title: title,
        description: description,
        priority: priority,
        status: status-pending,
        created-at: stacks-block-height,
        deadline: deadline,
        completed-at: none,
        evaporated-at: none,
        meeting-reference: meeting-reference,
        days-to-evaporate: none
      }
    )
    
    (var-set total-action-items (+ (var-get total-action-items) u1))
    (update-user-stats tx-sender "created")
    (update-user-stats assignee "assigned")
    
    (let (
      (meeting-stats (default-to
        { total-items: u0, completed: u0, evaporated: u0, pending: u0, persistence-score: u0 }
        (map-get? meeting-action-items { meeting-id: meeting-reference })
      ))
    )
      (map-set meeting-action-items
        { meeting-id: meeting-reference }
        (merge meeting-stats {
          total-items: (+ (get total-items meeting-stats) u1),
          pending: (+ (get pending meeting-stats) u1)
        })
      )
    )
    
    (map-set item-timeline
      { item-id: item-id, event-index: u0 }
      {
        event-type: "created",
        timestamp: stacks-block-height,
        actor: tx-sender,
        notes: "Action item created"
      }
    )
    
    (ok item-id)
  )
)

(define-public (update-status (item-id uint) (new-status uint))
  (let (
    (item (unwrap! (map-get? action-items { item-id: item-id }) err-not-found))
  )
    (asserts! (or (is-eq tx-sender (get creator item)) (is-eq tx-sender (get assignee item))) err-unauthorized)
    (asserts! (<= new-status status-abandoned) err-invalid-status)
    
    (if (is-eq new-status status-in-progress)
      (var-set in-progress-items (+ (var-get in-progress-items) u1))
      true
    )
    
    (map-set action-items
      { item-id: item-id }
      (merge item { status: new-status })
    )
    (ok true)
  )
)

(define-public (mark-completed (item-id uint))
  (let (
    (item (unwrap! (map-get? action-items { item-id: item-id }) err-not-found))
  )
    (asserts! (or (is-eq tx-sender (get creator item)) (is-eq tx-sender (get assignee item))) err-unauthorized)
    
    (map-set action-items
      { item-id: item-id }
      (merge item {
        status: status-completed,
        completed-at: (some stacks-block-height)
      })
    )
    
    (var-set completed-items (+ (var-get completed-items) u1))
    (update-user-stats (get assignee item) "completed")
    (update-meeting-stats (get meeting-reference item) "completed")
    
    (ok true)
  )
)

(define-public (mark-evaporated (item-id uint))
  (let (
    (item (unwrap! (map-get? action-items { item-id: item-id }) err-not-found))
    (days-elapsed (calculate-days-elapsed (get created-at item) stacks-block-height))
  )
    (asserts! (or (is-eq tx-sender (get creator item)) (is-eq tx-sender (get assignee item))) err-unauthorized)
    
    (map-set action-items
      { item-id: item-id }
      (merge item {
        status: status-evaporated,
        evaporated-at: (some stacks-block-height),
        days-to-evaporate: (some days-elapsed)
      })
    )
    
    (var-set evaporated-items (+ (var-get evaporated-items) u1))
    (update-user-stats (get assignee item) "evaporated")
    (update-meeting-stats (get meeting-reference item) "evaporated")
    
    (ok true)
  )
)

(define-public (mark-abandoned (item-id uint))
  (let (
    (item (unwrap! (map-get? action-items { item-id: item-id }) err-not-found))
  )
    (asserts! (or (is-eq tx-sender (get creator item)) (is-eq tx-sender (get assignee item))) err-unauthorized)
    
    (map-set action-items
      { item-id: item-id }
      (merge item { status: status-abandoned })
    )
    
    (var-set abandoned-items (+ (var-get abandoned-items) u1))
    (update-user-stats (get assignee item) "abandoned")
    
    (ok true)
  )
)

(define-public (add-timeline-event
    (item-id uint)
    (event-index uint)
    (event-type (string-ascii 20))
    (notes (string-ascii 200))
  )
  (let (
    (item (unwrap! (map-get? action-items { item-id: item-id }) err-not-found))
  )
    (asserts! (or (is-eq tx-sender (get creator item)) (is-eq tx-sender (get assignee item))) err-unauthorized)
    
    (map-set item-timeline
      { item-id: item-id, event-index: event-index }
      {
        event-type: event-type,
        timestamp: stacks-block-height,
        actor: tx-sender,
        notes: notes
      }
    )
    (ok true)
  )
)

;; read only functions
(define-read-only (get-action-item (item-id uint))
  (ok (map-get? action-items { item-id: item-id }))
)

(define-read-only (get-user-statistics (user principal))
  (ok (map-get? user-statistics { user: user }))
)

(define-read-only (get-meeting-statistics (meeting-id uint))
  (ok (map-get? meeting-action-items { meeting-id: meeting-id }))
)

(define-read-only (get-timeline-event (item-id uint) (event-index uint))
  (ok (map-get? item-timeline { item-id: item-id, event-index: event-index }))
)

(define-read-only (calculate-persistence-rate)
  (let (
    (total (var-get total-action-items))
    (completed (var-get completed-items))
  )
    (if (is-eq total u0)
      (ok u0)
      (ok (/ (* completed u100) total))
    )
  )
)

(define-read-only (calculate-evaporation-rate)
  (let (
    (total (var-get total-action-items))
    (evaporated (var-get evaporated-items))
  )
    (if (is-eq total u0)
      (ok u0)
      (ok (/ (* evaporated u100) total))
    )
  )
)

(define-read-only (get-global-statistics)
  (let (
    (total (var-get total-action-items))
    (completed (var-get completed-items))
    (evaporated (var-get evaporated-items))
  )
    (ok {
      total-items: total,
      completed: completed,
      evaporated: evaporated,
      abandoned: (var-get abandoned-items),
      in-progress: (var-get in-progress-items),
      persistence-rate: (if (> total u0) (/ (* completed u100) total) u0),
      evaporation-rate: (if (> total u0) (/ (* evaporated u100) total) u0)
    })
  )
)

(define-read-only (is-overdue? (item-id uint))
  (match (map-get? action-items { item-id: item-id })
    item (ok (and (> stacks-block-height (get deadline item)) (not (is-eq (get status item) status-completed))))
    err-not-found
  )
)

(define-read-only (get-item-age-in-days (item-id uint))
  (match (map-get? action-items { item-id: item-id })
    item (ok (calculate-days-elapsed (get created-at item) stacks-block-height))
    err-not-found
  )
)

(define-read-only (calculate-accountability-score (user principal))
  (match (map-get? user-statistics { user: user })
    stats
      (let (
        (completion (get completion-rate stats))
        (evaporation (get evaporation-rate stats))
      )
        (ok (if (> completion evaporation)
          (- completion evaporation)
          u0
        ))
      )
    (ok u0)
  )
)

