;; title: healthcare_worker_staffing_registry
;; version: 1.0.0
;; summary: Smart contract for Healthcare Worker Staffing Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-STATUS u400)
(define-constant ADMIN tx-sender)

(define-map workers
  { worker-id: uint }
  {
    name: (string-ascii 100),
    license-number: (string-ascii 50),
    specialization: (string-ascii 50),
    status: (string-ascii 20),
    hourly-rate: uint,
    registered-at: uint
  }
)

(define-map availability
  { worker-id: uint }
  {
    available: bool,
    next-available-block: uint,
    hours-per-week: uint
  }
)

(define-map assignments
  { assignment-id: uint }
  {
    worker-id: uint,
    facility-name: (string-ascii 100),
    shift-start: uint,
    shift-duration: uint,
    assigned-at: uint
  }
)

(define-data-var worker-counter uint u0)
(define-data-var assignment-counter uint u0)

(define-public (register-worker (name (string-ascii 100)) (license (string-ascii 50)) (spec (string-ascii 50)) (rate uint))
  (let ((worker-id (+ (var-get worker-counter) u1)))
    (if (is-some (map-get? workers { worker-id: worker-id }))
      (err ERR-ALREADY-EXISTS)
      (begin
        (map-set workers
          { worker-id: worker-id }
          {
            name: name,
            license-number: license,
            specialization: spec,
            status: "active",
            hourly-rate: rate,
            registered-at: burn-block-height
          }
        )
        (map-set availability
          { worker-id: worker-id }
          {
            available: true,
            next-available-block: burn-block-height,
            hours-per-week: u40
          }
        )
        (var-set worker-counter worker-id)
        (ok worker-id)
      )
    )
  )
)

(define-public (update-worker-status (worker-id uint) (new-status (string-ascii 20)))
  (let ((worker (map-get? workers { worker-id: worker-id })))
    (if (is-none worker)
      (err ERR-NOT-FOUND)
      (ok (map-set workers
        { worker-id: worker-id }
        (merge (unwrap-panic worker) { status: new-status })
      ))
    )
  )
)

(define-public (set-availability (worker-id uint) (available bool) (hours uint))
  (if (is-some (map-get? workers { worker-id: worker-id }))
    (ok (map-set availability
      { worker-id: worker-id }
      {
        available: available,
        next-available-block: burn-block-height,
        hours-per-week: hours
      }
    ))
    (err ERR-NOT-FOUND)
  )
)

(define-public (create-assignment (worker-id uint) (facility (string-ascii 100)) (shift-duration uint))
  (let ((assignment-id (+ (var-get assignment-counter) u1)))
    (if (and (is-some (map-get? workers { worker-id: worker-id })) (is-some (map-get? availability { worker-id: worker-id })))
      (begin
        (map-set assignments
          { assignment-id: assignment-id }
          {
            worker-id: worker-id,
            facility-name: facility,
            shift-start: burn-block-height,
            shift-duration: shift-duration,
            assigned-at: burn-block-height
          }
        )
        (var-set assignment-counter assignment-id)
        (ok assignment-id)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-worker (worker-id uint))
  (map-get? workers { worker-id: worker-id })
)

(define-read-only (get-worker-availability (worker-id uint))
  (map-get? availability { worker-id: worker-id })
)

(define-read-only (get-assignment (assignment-id uint))
  (map-get? assignments { assignment-id: assignment-id })
)
