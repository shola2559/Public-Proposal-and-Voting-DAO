(define-constant ERR_NOT_AUTHORIZED (err u400))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u401))
(define-constant ERR_ALREADY_SCORED (err u402))
(define-constant ERR_INVALID_SCORE (err u403))

(define-map proposer-reputation
  principal
  {
    total-proposals: uint,
    successful-proposals: uint,
    failed-proposals: uint,
    total-funding-received: uint,
    reputation-score: uint,
    last-updated: uint
  }
)

(define-map proposal-scores
  uint
  {
    proposer: principal,
    outcome: bool,
    funding-amount: uint,
    scored: bool,
    scored-at: uint
  }
)

(define-public (record-proposal-outcome
  (proposal-id uint)
  (success bool)
)
  (let
    (
      (proposal (unwrap! (contract-call? .Public-Proposal-and-Voting get-proposal proposal-id) ERR_PROPOSAL_NOT_FOUND))
      (proposer (get proposer proposal))
      (funding (get funding-amount proposal))
      (existing-score (map-get? proposal-scores proposal-id))
      (current-rep (default-to
        { total-proposals: u0, successful-proposals: u0, failed-proposals: u0, total-funding-received: u0, reputation-score: u50, last-updated: u0 }
        (map-get? proposer-reputation proposer)
      ))
    )
    (asserts! (is-none existing-score) ERR_ALREADY_SCORED)
    (asserts! (get executed proposal) ERR_NOT_AUTHORIZED)
    
    (map-set proposal-scores proposal-id {
      proposer: proposer,
      outcome: success,
      funding-amount: funding,
      scored: true,
      scored-at: stacks-block-height
    })
    
    (map-set proposer-reputation proposer {
      total-proposals: (+ (get total-proposals current-rep) u1),
      successful-proposals: (if success (+ (get successful-proposals current-rep) u1) (get successful-proposals current-rep)),
      failed-proposals: (if success (get failed-proposals current-rep) (+ (get failed-proposals current-rep) u1)),
      total-funding-received: (if success (+ (get total-funding-received current-rep) funding) (get total-funding-received current-rep)),
      reputation-score: (calculate-score (+ (get total-proposals current-rep) u1) 
                                         (if success (+ (get successful-proposals current-rep) u1) (get successful-proposals current-rep))),
      last-updated: stacks-block-height
    })
    
    (ok true)
  )
)

(define-read-only (calculate-score (total uint) (successful uint))
  (if (is-eq total u0)
    u50
    (/ (* successful u100) total)
  )
)

(define-read-only (get-proposer-reputation (proposer principal))
  (default-to
    { total-proposals: u0, successful-proposals: u0, failed-proposals: u0, total-funding-received: u0, reputation-score: u50, last-updated: u0 }
    (map-get? proposer-reputation proposer)
  )
)

(define-read-only (get-proposal-score (proposal-id uint))
  (map-get? proposal-scores proposal-id)
)
