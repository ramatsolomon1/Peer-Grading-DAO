(define-constant err-not-found (err u201))
(define-constant err-unauthorized (err u202))
(define-constant err-invalid-appeal (err u203))
(define-constant err-already-appealed (err u204))
(define-constant err-low-reputation (err u205))
(define-constant err-appeal-expired (err u206))

(define-constant min-reviewer-reputation u500)
(define-constant appeal-window-blocks u1440)

(define-data-var next-appeal-id uint u1)

(define-map appeals uint {
  assignment-id: uint,
  disputed-grader: principal,
  appealer: principal,
  original-score: uint,
  reason-hash: (string-ascii 64),
  created-at: uint,
  status: (string-ascii 10),
  reviewer: (optional principal),
  final-score: (optional uint)
})

(define-map appeal-tracker {assignment-id: uint, grader: principal} uint)

(define-map appeal-votes {appeal-id: uint, voter: principal} {
  support-appeal: bool,
  justification: (string-ascii 64)
})

(define-public (create-appeal 
  (assignment-id uint) 
  (disputed-grader principal) 
  (original-score uint)
  (reason-hash (string-ascii 64)))
  (let (
    (appeal-id (var-get next-appeal-id))
    (already-exists (is-some (map-get? appeal-tracker {assignment-id: assignment-id, grader: disputed-grader})))
  )
    (asserts! (not already-exists) err-already-appealed)
    (asserts! (and (>= original-score u0) (<= original-score u100)) err-invalid-appeal)
    
    (map-set appeals appeal-id {
      assignment-id: assignment-id,
      disputed-grader: disputed-grader,
      appealer: tx-sender,
      original-score: original-score,
      reason-hash: reason-hash,
      created-at: stacks-block-height,
      status: "pending",
      reviewer: none,
      final-score: none
    })
    (map-set appeal-tracker {assignment-id: assignment-id, grader: disputed-grader} appeal-id)
    (var-set next-appeal-id (+ appeal-id u1))
    (ok appeal-id)))

(define-public (review-appeal (appeal-id uint) (new-score uint) (uphold-appeal bool))
  (let (
    (appeal (unwrap! (map-get? appeals appeal-id) err-not-found))
    (grader-info (unwrap! (contract-call? .Peer-Grading-DAO get-grader-info tx-sender) err-unauthorized))
  )
    (asserts! (>= (get reputation grader-info) min-reviewer-reputation) err-low-reputation)
    (asserts! (is-eq (get status appeal) "pending") err-invalid-appeal)
    (asserts! (and (>= new-score u0) (<= new-score u100)) err-invalid-appeal)
    
    (map-set appeals appeal-id (merge appeal {
      status: (if uphold-appeal "upheld" "rejected"),
      reviewer: (some tx-sender),
      final-score: (some new-score)
    }))
    (ok true)))

(define-read-only (get-appeal (appeal-id uint))
  (map-get? appeals appeal-id))

(define-read-only (has-appeal (assignment-id uint) (grader principal))
  (is-some (map-get? appeal-tracker {assignment-id: assignment-id, grader: grader})))

(define-read-only (can-review-appeals (grader principal))
  (match (contract-call? .Peer-Grading-DAO get-grader-info grader)
    info (>= (get reputation info) min-reviewer-reputation)
    false))
