;; StackWork - Decentralized Job Board on Stacks
;; A trustless platform for connecting employers with freelancers

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-job-closed (err u105))
(define-constant err-already-applied (err u106))
(define-constant err-insufficient-funds (err u107))

;; Platform fee (2.5% = 250 basis points)
(define-data-var platform-fee-bps uint u250)

;; Data Variables
(define-data-var job-nonce uint u0)
(define-data-var application-nonce uint u0)

;; Job status types
(define-constant STATUS-OPEN u1)
(define-constant STATUS-IN-PROGRESS u2)
(define-constant STATUS-COMPLETED u3)
(define-constant STATUS-CANCELLED u4)

;; Data Maps
(define-map jobs
  uint
  {
    employer: principal,
    title: (string-ascii 100),
    description: (string-utf8 500),
    budget: uint,
    escrow-amount: uint,
    status: uint,
    selected-freelancer: (optional principal),
    created-at: uint,
    deadline: uint
  }
)

(define-map applications
  uint
  {
    job-id: uint,
    freelancer: principal,
    proposal: (string-utf8 500),
    bid-amount: uint,
    applied-at: uint
  }
)

(define-map job-applications
  { job-id: uint, freelancer: principal }
  uint
)

(define-map user-profiles
  principal
  {
    username: (string-ascii 50),
    bio: (string-utf8 200),
    jobs-completed: uint,
    total-earned: uint,
    rating: uint
  }
)

;; Read-only functions
(define-read-only (get-job (job-id uint))
  (map-get? jobs job-id)
)

(define-read-only (get-application (application-id uint))
  (map-get? applications application-id)
)

(define-read-only (get-user-profile (user principal))
  (map-get? user-profiles user)
)

(define-read-only (get-platform-fee)
  (var-get platform-fee-bps)
)

(define-read-only (has-applied (job-id uint) (freelancer principal))
  (is-some (map-get? job-applications { job-id: job-id, freelancer: freelancer }))
)

(define-read-only (get-current-block-height)
  stacks-block-height
)

;; Public functions

;; Create user profile
(define-public (create-profile (username (string-ascii 50)) (bio (string-utf8 200)))
  (let
    (
      (existing-profile (map-get? user-profiles tx-sender))
    )
    (asserts! (is-none existing-profile) err-already-exists)
    (ok (map-set user-profiles tx-sender {
      username: username,
      bio: bio,
      jobs-completed: u0,
      total-earned: u0,
      rating: u0
    }))
  )
)

;; Post a new job
(define-public (post-job 
  (title (string-ascii 100))
  (description (string-utf8 500))
  (budget uint)
  (deadline uint))
  (let
    (
      (job-id (+ (var-get job-nonce) u1))
    )
    (asserts! (> budget u0) err-invalid-amount)
    
    ;; Transfer escrow to contract
    (try! (stx-transfer? budget tx-sender (as-contract tx-sender)))
    
    (map-set jobs job-id {
      employer: tx-sender,
      title: title,
      description: description,
      budget: budget,
      escrow-amount: budget,
      status: STATUS-OPEN,
      selected-freelancer: none,
      created-at: stacks-block-height,
      deadline: deadline
    })
    
    (var-set job-nonce job-id)
    (ok job-id)
  )
)

;; Apply to a job
(define-public (apply-to-job
  (job-id uint)
  (proposal (string-utf8 500))
  (bid-amount uint))
  (let
    (
      (job (unwrap! (map-get? jobs job-id) err-not-found))
      (application-id (+ (var-get application-nonce) u1))
    )
    (asserts! (is-eq (get status job) STATUS-OPEN) err-job-closed)
    (asserts! (not (has-applied job-id tx-sender)) err-already-applied)
    (asserts! (<= bid-amount (get budget job)) err-invalid-amount)
    
    (map-set applications application-id {
      job-id: job-id,
      freelancer: tx-sender,
      proposal: proposal,
      bid-amount: bid-amount,
      applied-at: stacks-block-height
    })
    
    (map-set job-applications 
      { job-id: job-id, freelancer: tx-sender }
      application-id
    )
    
    (var-set application-nonce application-id)
    (ok application-id)
  )
)

;; Employer selects a freelancer
(define-public (select-freelancer (job-id uint) (freelancer principal))
  (let
    (
      (job (unwrap! (map-get? jobs job-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get employer job)) err-unauthorized)
    (asserts! (is-eq (get status job) STATUS-OPEN) err-job-closed)
    (asserts! (has-applied job-id freelancer) err-not-found)
    
    (map-set jobs job-id (merge job {
      status: STATUS-IN-PROGRESS,
      selected-freelancer: (some freelancer)
    }))
    
    (ok true)
  )
)

;; Complete job and release payment
(define-public (complete-job (job-id uint))
  (let
    (
      (job (unwrap! (map-get? jobs job-id) err-not-found))
      (freelancer (unwrap! (get selected-freelancer job) err-not-found))
      (escrow (get escrow-amount job))
      (fee (/ (* escrow (var-get platform-fee-bps)) u10000))
      (payment (- escrow fee))
      (profile (default-to 
        { username: "", bio: u"", jobs-completed: u0, total-earned: u0, rating: u0 }
        (map-get? user-profiles freelancer)))
    )
    (asserts! (is-eq tx-sender (get employer job)) err-unauthorized)
    (asserts! (is-eq (get status job) STATUS-IN-PROGRESS) err-job-closed)
    
    ;; Transfer payment to freelancer
    (try! (as-contract (stx-transfer? payment tx-sender freelancer)))
    
    ;; Transfer fee to contract owner
    (try! (as-contract (stx-transfer? fee tx-sender contract-owner)))
    
    ;; Update job status
    (map-set jobs job-id (merge job { status: STATUS-COMPLETED }))
    
    ;; Update freelancer profile
    (map-set user-profiles freelancer (merge profile {
      jobs-completed: (+ (get jobs-completed profile) u1),
      total-earned: (+ (get total-earned profile) payment)
    }))
    
    (ok true)
  )
)

;; Cancel job and refund escrow
(define-public (cancel-job (job-id uint))
  (let
    (
      (job (unwrap! (map-get? jobs job-id) err-not-found))
      (escrow (get escrow-amount job))
    )
    (asserts! (is-eq tx-sender (get employer job)) err-unauthorized)
    (asserts! (is-eq (get status job) STATUS-OPEN) err-job-closed)
    
    ;; Refund escrow to employer
    (try! (as-contract (stx-transfer? escrow tx-sender (get employer job))))
    
    ;; Update job status
    (map-set jobs job-id (merge job { 
      status: STATUS-CANCELLED,
      escrow-amount: u0
    }))
    
    (ok true)
  )
)

;; Admin: Update platform fee
(define-public (set-platform-fee (new-fee-bps uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee-bps u1000) err-invalid-amount) ;; Max 10%
    (var-set platform-fee-bps new-fee-bps)
    (ok true)
  )
)