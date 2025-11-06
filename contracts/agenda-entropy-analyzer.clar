;; title: agenda-entropy-analyzer
;; version: 1.0.0
;; summary: Measures how quickly meetings drift from the agenda into chaos
;; description: Tracks entropy scores, agenda drift metrics, and provides historical analysis
;; of meeting chaos patterns on the blockchain

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-entropy (err u101))
(define-constant err-meeting-not-found (err u102))
(define-constant err-invalid-meeting-id (err u103))
(define-constant err-meeting-exists (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-invalid-duration (err u106))
(define-constant err-no-meetings (err u107))

(define-constant max-entropy-score u100)
(define-constant min-entropy-score u0)
(define-constant chaos-threshold u75)
(define-constant stable-threshold u25)

;; data vars
(define-data-var total-meetings uint u0)
(define-data-var total-entropy-sum uint u0)
(define-data-var high-chaos-count uint u0)
(define-data-var stable-meeting-count uint u0)

;; data maps
(define-map meetings
  { meeting-id: uint }
  {
    organizer: principal,
    entropy-score: uint,
    drift-percentage: uint,
    duration-minutes: uint,
    participants: uint,
    chaos-level: (string-ascii 20),
    timestamp: uint,
    agenda-items: uint,
    completed-items: uint
  }
)

(define-map organizer-stats
  { organizer: principal }
  {
    total-meetings: uint,
    average-entropy: uint,
    best-entropy: uint,
    worst-entropy: uint,
    chaos-meetings: uint
  }
)

(define-map meeting-participants
  { meeting-id: uint, participant: principal }
  { engagement-score: uint, nod-count: uint }
)

;; private functions
(define-private (calculate-chaos-level (entropy uint))
  (if (>= entropy chaos-threshold)
    "high-chaos"
    (if (<= entropy stable-threshold)
      "stable"
      "moderate"
    )
  )
)

(define-private (update-organizer-stats (organizer principal) (entropy uint) (is-chaos bool))
  (let (
    (current-stats (default-to 
      { total-meetings: u0, average-entropy: u0, best-entropy: max-entropy-score, 
        worst-entropy: u0, chaos-meetings: u0 }
      (map-get? organizer-stats { organizer: organizer })
    ))
    (new-total (+ (get total-meetings current-stats) u1))
    (new-sum (+ (* (get average-entropy current-stats) (get total-meetings current-stats)) entropy))
    (new-avg (/ new-sum new-total))
    (new-best (if (< entropy (get best-entropy current-stats)) entropy (get best-entropy current-stats)))
    (new-worst (if (> entropy (get worst-entropy current-stats)) entropy (get worst-entropy current-stats)))
    (new-chaos (if is-chaos (+ (get chaos-meetings current-stats) u1) (get chaos-meetings current-stats)))
  )
    (map-set organizer-stats
      { organizer: organizer }
      {
        total-meetings: new-total,
        average-entropy: new-avg,
        best-entropy: new-best,
        worst-entropy: new-worst,
        chaos-meetings: new-chaos
      }
    )
  )
)

(define-private (calculate-drift-percentage (completed uint) (total uint))
  (if (is-eq total u0)
    u100
    (let ((completion-rate (/ (* completed u100) total)))
      (- u100 completion-rate)
    )
  )
)

;; public functions
(define-public (record-meeting-entropy 
    (meeting-id uint)
    (entropy-score uint)
    (duration-minutes uint)
    (participants uint)
    (agenda-items uint)
    (completed-items uint)
  )
  (let (
    (organizer tx-sender)
    (drift-pct (calculate-drift-percentage completed-items agenda-items))
    (chaos-lvl (calculate-chaos-level entropy-score))
    (is-chaos (>= entropy-score chaos-threshold))
  )
    (asserts! (and (>= entropy-score min-entropy-score) (<= entropy-score max-entropy-score)) err-invalid-entropy)
    (asserts! (> duration-minutes u0) err-invalid-duration)
    (asserts! (is-none (map-get? meetings { meeting-id: meeting-id })) err-meeting-exists)
    
    (map-set meetings
      { meeting-id: meeting-id }
      {
        organizer: organizer,
        entropy-score: entropy-score,
        drift-percentage: drift-pct,
        duration-minutes: duration-minutes,
        participants: participants,
        chaos-level: chaos-lvl,
        timestamp: stacks-block-height,
        agenda-items: agenda-items,
        completed-items: completed-items
      }
    )
    
    (var-set total-meetings (+ (var-get total-meetings) u1))
    (var-set total-entropy-sum (+ (var-get total-entropy-sum) entropy-score))
    
    (if is-chaos
      (var-set high-chaos-count (+ (var-get high-chaos-count) u1))
      (if (<= entropy-score stable-threshold)
        (var-set stable-meeting-count (+ (var-get stable-meeting-count) u1))
        true
      )
    )
    
    (update-organizer-stats organizer entropy-score is-chaos)
    (ok meeting-id)
  )
)

(define-public (record-participant-engagement 
    (meeting-id uint)
    (participant principal)
    (engagement-score uint)
    (nod-count uint)
  )
  (begin
    (asserts! (is-some (map-get? meetings { meeting-id: meeting-id })) err-meeting-not-found)
    (asserts! (<= engagement-score u100) err-invalid-entropy)
    
    (map-set meeting-participants
      { meeting-id: meeting-id, participant: participant }
      { engagement-score: engagement-score, nod-count: nod-count }
    )
    (ok true)
  )
)

(define-public (update-meeting-completion 
    (meeting-id uint)
    (new-completed-items uint)
  )
  (let (
    (meeting (unwrap! (map-get? meetings { meeting-id: meeting-id }) err-meeting-not-found))
  )
    (asserts! (is-eq (get organizer meeting) tx-sender) err-unauthorized)
    (asserts! (<= new-completed-items (get agenda-items meeting)) err-invalid-meeting-id)
    
    (map-set meetings
      { meeting-id: meeting-id }
      (merge meeting {
        completed-items: new-completed-items,
        drift-percentage: (calculate-drift-percentage new-completed-items (get agenda-items meeting))
      })
    )
    (ok true)
  )
)

;; read only functions
(define-read-only (get-meeting-entropy (meeting-id uint))
  (ok (map-get? meetings { meeting-id: meeting-id }))
)

(define-read-only (get-participant-engagement (meeting-id uint) (participant principal))
  (ok (map-get? meeting-participants { meeting-id: meeting-id, participant: participant }))
)

(define-read-only (calculate-average-entropy)
  (let ((total (var-get total-meetings)))
    (if (is-eq total u0)
      (ok u0)
      (ok (/ (var-get total-entropy-sum) total))
    )
  )
)

(define-read-only (get-chaos-statistics)
  (let ((total (var-get total-meetings)))
    (if (is-eq total u0)
      (ok { 
        total-meetings: u0,
        high-chaos-count: u0,
        stable-count: u0,
        chaos-percentage: u0,
        stable-percentage: u0,
        average-entropy: u0
      })
      (ok {
        total-meetings: total,
        high-chaos-count: (var-get high-chaos-count),
        stable-count: (var-get stable-meeting-count),
        chaos-percentage: (/ (* (var-get high-chaos-count) u100) total),
        stable-percentage: (/ (* (var-get stable-meeting-count) u100) total),
        average-entropy: (/ (var-get total-entropy-sum) total)
      })
    )
  )
)

(define-read-only (get-organizer-statistics (organizer principal))
  (ok (map-get? organizer-stats { organizer: organizer }))
)

(define-read-only (calculate-survivability-score (entropy uint) (nod-count uint))
  (let (
    (entropy-factor (- max-entropy-score entropy))
    (nod-factor (* nod-count u5))
    (raw-score (+ entropy-factor nod-factor))
  )
    (ok (if (> raw-score max-entropy-score) max-entropy-score raw-score))
  )
)

(define-read-only (get-minimum-nods-required (entropy uint) (target-engagement uint))
  (if (>= entropy target-engagement)
    (ok u0)
    (let ((deficit (- target-engagement entropy)))
      (ok (/ deficit u5))
    )
  )
)

(define-read-only (get-total-meetings)
  (ok (var-get total-meetings))
)

(define-read-only (is-meeting-chaotic? (meeting-id uint))
  (match (map-get? meetings { meeting-id: meeting-id })
    meeting (ok (>= (get entropy-score meeting) chaos-threshold))
    err-meeting-not-found
  )
)

