;; Accommodation System Contract
;; Manages accessibility accommodation requests and approvals

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u300))
(define-constant ERR-REQUEST-NOT-FOUND (err u301))
(define-constant ERR-INVALID-INPUT (err u302))
(define-constant ERR-REQUEST-ALREADY-PROCESSED (err u303))
(define-constant ERR-PROVIDER-NOT-FOUND (err u304))

;; Data Variables
(define-data-var next-request-id uint u1)
(define-data-var total-requests uint u0)

;; Data Maps
(define-map accommodation-requests
  { request-id: uint }
  {
    requester: principal,
    accommodation-type: (string-ascii 100),
    description: (string-ascii 500),
    urgency: (string-ascii 20),
    location: (string-ascii 100),
    requested-date: uint,
    needed-by-date: uint,
    status: (string-ascii 20),
    assigned-provider: (optional principal),
    approval-date: (optional uint),
    completion-date: (optional uint),
    cost-estimate: uint,
    actual-cost: uint,
    notes: (string-ascii 500)
  }
)

(define-map user-accommodations
  { user: principal }
  {
    request-ids: (list 50 uint),
    active-accommodations: (list 20 uint)
  }
)

(define-map accommodation-types
  { type-name: (string-ascii 100) }
  {
    category: (string-ascii 50),
    description: (string-ascii 300),
    typical-cost: uint,
    processing-time: uint,
    requires-assessment: bool,
    active: bool
  }
)

(define-map provider-assignments
  { provider: principal, request-id: uint }
  {
    assigned-date: uint,
    estimated-completion: uint,
    progress-notes: (string-ascii 500),
    completion-status: (string-ascii 20)
  }
)

(define-map accommodation-assessments
  { request-id: uint }
  {
    assessor: principal,
    assessment-date: uint,
    findings: (string-ascii 1000),
    recommendations: (string-ascii 1000),
    approved: bool,
    modifications-needed: (string-ascii 500)
  }
)

;; Authorization Functions
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

(define-private (is-request-owner (request-id uint))
  (match (map-get? accommodation-requests { request-id: request-id })
    request (is-eq tx-sender (get requester request))
    false
  )
)

;; Request Management Functions
(define-public (submit-accommodation-request
  (accommodation-type (string-ascii 100))
  (description (string-ascii 500))
  (urgency (string-ascii 20))
  (location (string-ascii 100))
  (needed-by-date uint))
  (let
    (
      (request-id (var-get next-request-id))
      (current-block block-height)
    )
    (asserts! (> (len accommodation-type) u0) ERR-INVALID-INPUT)
    (asserts! (> (len description) u0) ERR-INVALID-INPUT)
    (asserts! (> needed-by-date current-block) ERR-INVALID-INPUT)

    (map-set accommodation-requests
      { request-id: request-id }
      {
        requester: tx-sender,
        accommodation-type: accommodation-type,
        description: description,
        urgency: urgency,
        location: location,
        requested-date: current-block,
        needed-by-date: needed-by-date,
        status: "submitted",
        assigned-provider: none,
        approval-date: none,
        completion-date: none,
        cost-estimate: u0,
        actual-cost: u0,
        notes: ""
      }
    )

    ;; Update user accommodations
    (match (map-get? user-accommodations { user: tx-sender })
      existing-accommodations
        (map-set user-accommodations
          { user: tx-sender }
          {
            request-ids: (unwrap! (as-max-len? (append (get request-ids existing-accommodations) request-id) u50) ERR-INVALID-INPUT),
            active-accommodations: (get active-accommodations existing-accommodations)
          }
        )
      (map-set user-accommodations
        { user: tx-sender }
        {
          request-ids: (list request-id),
          active-accommodations: (list)
        }
      )
    )

    (var-set next-request-id (+ request-id u1))
    (var-set total-requests (+ (var-get total-requests) u1))

    (ok request-id)
  )
)

(define-public (review-request (request-id uint) (approved bool) (cost-estimate uint) (notes (string-ascii 500)))
  (let
    (
      (request (unwrap! (map-get? accommodation-requests { request-id: request-id }) ERR-REQUEST-NOT-FOUND))
      (current-block block-height)
      (new-status (if approved "approved" "denied"))
    )
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status request) "submitted") ERR-REQUEST-ALREADY-PROCESSED)

    (map-set accommodation-requests
      { request-id: request-id }
      (merge request {
        status: new-status,
        approval-date: (some current-block),
        cost-estimate: cost-estimate,
        notes: notes
      })
    )

    (ok approved)
  )
)

(define-public (assign-provider (request-id uint) (provider principal) (estimated-completion uint))
  (let
    (
      (request (unwrap! (map-get? accommodation-requests { request-id: request-id }) ERR-REQUEST-NOT-FOUND))
      (current-block block-height)
    )
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status request) "approved") ERR-INVALID-INPUT)
    (asserts! (> estimated-completion current-block) ERR-INVALID-INPUT)

    ;; Update request with assigned provider
    (map-set accommodation-requests
      { request-id: request-id }
      (merge request {
        assigned-provider: (some provider),
        status: "assigned"
      })
    )

    ;; Create provider assignment record
    (map-set provider-assignments
      { provider: provider, request-id: request-id }
      {
        assigned-date: current-block,
        estimated-completion: estimated-completion,
        progress-notes: "",
        completion-status: "assigned"
      }
    )

    (ok true)
  )
)

(define-public (update-progress (request-id uint) (progress-notes (string-ascii 500)) (completion-status (string-ascii 20)))
  (let
    (
      (request (unwrap! (map-get? accommodation-requests { request-id: request-id }) ERR-REQUEST-NOT-FOUND))
      (assignment (unwrap! (map-get? provider-assignments { provider: tx-sender, request-id: request-id }) ERR-NOT-AUTHORIZED))
    )
    (asserts! (is-some (get assigned-provider request)) ERR-INVALID-INPUT)
    (asserts! (is-eq tx-sender (unwrap-panic (get assigned-provider request))) ERR-NOT-AUTHORIZED)

    (map-set provider-assignments
      { provider: tx-sender, request-id: request-id }
      (merge assignment {
        progress-notes: progress-notes,
        completion-status: completion-status
      })
    )

    ;; Update request status if completed
    (if (is-eq completion-status "completed")
      (map-set accommodation-requests
        { request-id: request-id }
        (merge request {
          status: "completed",
          completion-date: (some block-height)
        })
      )
      true
    )

    (ok true)
  )
)

(define-public (complete-accommodation (request-id uint) (actual-cost uint))
  (let
    (
      (request (unwrap! (map-get? accommodation-requests { request-id: request-id }) ERR-REQUEST-NOT-FOUND))
      (current-block block-height)
    )
    (asserts! (or (is-contract-owner)
                  (and (is-some (get assigned-provider request))
                       (is-eq tx-sender (unwrap-panic (get assigned-provider request))))) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status request) "assigned") ERR-INVALID-INPUT)

    (map-set accommodation-requests
      { request-id: request-id }
      (merge request {
        status: "completed",
        completion-date: (some current-block),
        actual-cost: actual-cost
      })
    )

    ;; Add to user's active accommodations
    (match (map-get? user-accommodations { user: (get requester request) })
      existing-accommodations
        (map-set user-accommodations
          { user: (get requester request) }
          {
            request-ids: (get request-ids existing-accommodations),
            active-accommodations: (unwrap! (as-max-len? (append (get active-accommodations existing-accommodations) request-id) u20) ERR-INVALID-INPUT)
          }
        )
      true
    )

    (ok true)
  )
)

;; Assessment Functions
(define-public (conduct-assessment (request-id uint) (findings (string-ascii 1000)) (recommendations (string-ascii 1000)) (approved bool))
  (let
    (
      (request (unwrap! (map-get? accommodation-requests { request-id: request-id }) ERR-REQUEST-NOT-FOUND))
    )
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)

    (map-set accommodation-assessments
      { request-id: request-id }
      {
        assessor: tx-sender,
        assessment-date: block-height,
        findings: findings,
        recommendations: recommendations,
        approved: approved,
        modifications-needed: ""
      }
    )

    (ok true)
  )
)

;; Query Functions
(define-read-only (get-accommodation-request (request-id uint))
  (map-get? accommodation-requests { request-id: request-id })
)

(define-read-only (get-user-accommodations (user principal))
  (map-get? user-accommodations { user: user })
)

(define-read-only (get-accommodation-type (type-name (string-ascii 100)))
  (map-get? accommodation-types { type-name: type-name })
)

(define-read-only (get-provider-assignment (provider principal) (request-id uint))
  (map-get? provider-assignments { provider: provider, request-id: request-id })
)

(define-read-only (get-assessment (request-id uint))
  (map-get? accommodation-assessments { request-id: request-id })
)

(define-read-only (get-total-requests)
  (var-get total-requests)
)

;; Admin Functions
(define-public (add-accommodation-type
  (type-name (string-ascii 100))
  (category (string-ascii 50))
  (description (string-ascii 300))
  (typical-cost uint)
  (processing-time uint)
  (requires-assessment bool))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (> (len type-name) u0) ERR-INVALID-INPUT)

    (map-set accommodation-types
      { type-name: type-name }
      {
        category: category,
        description: description,
        typical-cost: typical-cost,
        processing-time: processing-time,
        requires-assessment: requires-assessment,
        active: true
      }
    )

    (ok true)
  )
)
