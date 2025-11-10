(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u300))
(define-constant err-not-found (err u301))
(define-constant err-already-reported (err u302))
(define-constant err-invalid-claim (err u303))

(define-map duplicate-claims uint {
  original: uint,
  reports: uint,
  confirmed: bool
})

(define-map duplicate-votes {suspect: uint, reporter: principal} bool)

(define-public (report-duplicate (suspect uint) (original uint))
  (let (
    (sus (unwrap! (contract-call? .Peer-Grading-DAO get-assignment suspect) err-not-found))
    (ori (unwrap! (contract-call? .Peer-Grading-DAO get-assignment original) err-not-found))
  )
    (asserts! (not (is-eq suspect original)) err-invalid-claim)
    (asserts! (is-eq (get content-hash sus) (get content-hash ori)) err-invalid-claim)
    (asserts! (not (is-some (map-get? duplicate-votes {suspect: suspect, reporter: tx-sender}))) err-already-reported)
    (match (map-get? duplicate-claims suspect)
      claim (begin
        (asserts! (is-eq original (get original claim)) err-invalid-claim)
        (map-set duplicate-claims suspect (merge claim {reports: (+ (get reports claim) u1)})))
      (map-set duplicate-claims suspect {original: original, reports: u1, confirmed: false}))
    (map-set duplicate-votes {suspect: suspect, reporter: tx-sender} true)
    (ok true)))

(define-public (set-duplicate-confirmed (suspect uint) (is-confirmed bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (let ((claim (unwrap! (map-get? duplicate-claims suspect) err-not-found)))
      (map-set duplicate-claims suspect (merge claim {confirmed: is-confirmed}))
      (ok true))))

(define-read-only (get-duplicate-claim (suspect uint))
  (map-get? duplicate-claims suspect))

(define-read-only (has-reported-duplicate (suspect uint) (reporter principal))
  (is-some (map-get? duplicate-votes {suspect: suspect, reporter: reporter})))

(define-read-only (get-report-count (suspect uint))
  (match (map-get? duplicate-claims suspect)
    claim (some (get reports claim))
    none))

(define-read-only (is-confirmed-duplicate (suspect uint))
  (match (map-get? duplicate-claims suspect)
    claim (get confirmed claim)
    false))
