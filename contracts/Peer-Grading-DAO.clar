(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-grade (err u103))
(define-constant err-already-graded (err u104))
(define-constant err-self-grading (err u105))
(define-constant err-not-grader (err u106))

(define-data-var next-assignment-id uint u1)
(define-data-var grader-fee uint u1000000)

(define-data-var deadline-bonus-rate uint u500000)
(define-data-var late-penalty-rate uint u250000)

(define-map assignments uint {
  submitter: principal,
  title: (string-ascii 100),
  content-hash: (string-ascii 64),
  submission-block: uint,
  required-grades: uint,
  total-score: uint,
  grade-count: uint,
  is-finalized: bool
})

(define-map grades {assignment-id: uint, grader: principal} {
  score: uint,
  feedback-hash: (string-ascii 64),
  graded-at: uint
})

(define-map graders principal {
  reputation: uint,
  total-grades: uint,
  is-active: bool
})

(define-map assignment-graders {assignment-id: uint, grader: principal} bool)

(define-public (register-grader)
  (begin
    (map-set graders tx-sender {
      reputation: u100,
      total-grades: u0,
      is-active: true
    })
    (ok true)))

(define-public (deactivate-grader)
  (let ((grader-info (unwrap! (map-get? graders tx-sender) err-not-grader)))
    (map-set graders tx-sender (merge grader-info {is-active: false}))
    (ok true)))

(define-public (submit-assignment (title (string-ascii 100)) (content-hash (string-ascii 64)) (required-grades uint))
  (let ((assignment-id (var-get next-assignment-id)))
    (map-set assignments assignment-id {
      submitter: tx-sender,
      title: title,
      content-hash: content-hash,
      submission-block: stacks-block-height,
      required-grades: required-grades,
      total-score: u0,
      grade-count: u0,
      is-finalized: false
    })
    (var-set next-assignment-id (+ assignment-id u1))
    (ok assignment-id)))

(define-public (grade-assignment (assignment-id uint) (score uint) (feedback-hash (string-ascii 64)))
  (let (
    (assignment (unwrap! (map-get? assignments assignment-id) err-not-found))
    (grader-info (unwrap! (map-get? graders tx-sender) err-not-grader))
    (already-graded (is-some (map-get? grades {assignment-id: assignment-id, grader: tx-sender})))
  )
    (asserts! (get is-active grader-info) err-not-grader)
    (asserts! (not (is-eq tx-sender (get submitter assignment))) err-self-grading)
    (asserts! (and (>= score u0) (<= score u100)) err-invalid-grade)
    (asserts! (not already-graded) err-already-graded)
    (asserts! (not (get is-finalized assignment)) err-unauthorized)
    
    (map-set grades {assignment-id: assignment-id, grader: tx-sender} {
      score: score,
      feedback-hash: feedback-hash,
      graded-at: stacks-block-height
    })
    
    (map-set assignment-graders {assignment-id: assignment-id, grader: tx-sender} true)
    
    (let (
      (new-total-score (+ (get total-score assignment) score))
      (new-grade-count (+ (get grade-count assignment) u1))
      (is-complete (>= new-grade-count (get required-grades assignment)))
    )
      (map-set assignments assignment-id (merge assignment {
        total-score: new-total-score,
        grade-count: new-grade-count,
        is-finalized: is-complete
      }))
      
      (map-set graders tx-sender (merge grader-info {
        total-grades: (+ (get total-grades grader-info) u1),
        reputation: (+ (get reputation grader-info) u1)
      }))
      
      (if is-complete
        (try! (stx-transfer? (var-get grader-fee) contract-owner tx-sender))
        true)
      
      (ok true))))

(define-public (set-grader-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set grader-fee new-fee)
    (ok true)))

(define-read-only (get-assignment (assignment-id uint))
  (map-get? assignments assignment-id))

(define-read-only (get-assignment-grade (assignment-id uint))
  (let ((assignment (unwrap! (map-get? assignments assignment-id) (some {average-score: u0, total-grades: u0, is-finalized: false}))))
    (if (> (get grade-count assignment) u0)
      (some {
        average-score: (/ (get total-score assignment) (get grade-count assignment)),
        total-grades: (get grade-count assignment),
        is-finalized: (get is-finalized assignment)
      })
      (some {average-score: u0, total-grades: u0, is-finalized: false}))))

(define-read-only (get-grade-details (assignment-id uint) (grader principal))
  (map-get? grades {assignment-id: assignment-id, grader: grader}))

(define-read-only (get-grader-info (grader principal))
  (map-get? graders grader))

(define-read-only (has-graded (assignment-id uint) (grader principal))
  (is-some (map-get? assignment-graders {assignment-id: assignment-id, grader: grader})))

(define-read-only (get-next-assignment-id)
  (var-get next-assignment-id))

(define-read-only (get-grader-fee)
  (var-get grader-fee))

(define-read-only (get-assignment-count)
  (- (var-get next-assignment-id) u1))

(define-read-only (is-assignment-pending (assignment-id uint))
  (match (map-get? assignments assignment-id)
    assignment (not (get is-finalized assignment))
    false))

(define-read-only (get-assignment-submitter (assignment-id uint))
  (match (map-get? assignments assignment-id)
    assignment (some (get submitter assignment))
    none))


(define-map assignment-deadlines uint {
  grading-deadline: (optional uint),
  has-deadline: bool
})

(define-public (submit-assignment-with-deadline 
  (title (string-ascii 100)) 
  (content-hash (string-ascii 64)) 
  (required-grades uint) 
  (deadline-blocks (optional uint)))
  (let ((assignment-id (var-get next-assignment-id)))
    (map-set assignments assignment-id {
      submitter: tx-sender,
      title: title,
      content-hash: content-hash,
      submission-block: stacks-block-height,
      required-grades: required-grades,
      total-score: u0,
      grade-count: u0,
      is-finalized: false
    })
    (map-set assignment-deadlines assignment-id {
      grading-deadline: (match deadline-blocks
        blocks (some (+ stacks-block-height blocks))
        none),
      has-deadline: (is-some deadline-blocks)
    })
    (var-set next-assignment-id (+ assignment-id u1))
    (ok assignment-id)))

(define-private (calculate-grader-reward (assignment-id uint))
  (let (
    (base-fee (var-get grader-fee))
    (deadline-info (map-get? assignment-deadlines assignment-id))
  )
    (match deadline-info
      info (if (get has-deadline info)
        (match (get grading-deadline info)
          deadline (if (<= stacks-block-height deadline)
            (+ base-fee (var-get deadline-bonus-rate))
            (- base-fee (var-get late-penalty-rate)))
          base-fee)
        base-fee)
      base-fee)))

(define-public (set-deadline-bonus (bonus uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set deadline-bonus-rate bonus)
    (ok true)))

(define-public (set-late-penalty (penalty uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set late-penalty-rate penalty)
    (ok true)))

(define-read-only (get-assignment-deadline (assignment-id uint))
  (map-get? assignment-deadlines assignment-id))

(define-read-only (is-deadline-missed (assignment-id uint))
  (match (map-get? assignment-deadlines assignment-id)
    deadline-info (if (get has-deadline deadline-info)
      (match (get grading-deadline deadline-info)
        deadline (> stacks-block-height deadline)
        false)
      false)
    false))

(define-read-only (get-grading-reward (assignment-id uint))
  (calculate-grader-reward assignment-id))
