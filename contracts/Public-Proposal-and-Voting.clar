(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u101))
(define-constant ERR_VOTING_ENDED (err u102))
(define-constant ERR_VOTING_NOT_ENDED (err u103))
(define-constant ERR_ALREADY_VOTED (err u104))
(define-constant ERR_PROPOSAL_EXECUTED (err u105))
(define-constant ERR_INSUFFICIENT_VOTES (err u106))
(define-constant ERR_INVALID_VOTING_PERIOD (err u107))
(define-constant ERR_EMPTY_TITLE (err u108))
(define-constant ERR_EMPTY_DESCRIPTION (err u109))

(define-constant MIN_VOTING_PERIOD u144)
(define-constant MAX_VOTING_PERIOD u4320)
(define-constant QUORUM_THRESHOLD u10)

(define-data-var proposal-counter uint u0)
(define-data-var dao-treasury uint u0)

(define-constant ERR_INSUFFICIENT_BOND (err u110))
(define-constant ERR_BOND_TRANSFER_FAILED (err u111))
(define-constant ERR_INVALID_BOND_AMOUNT (err u112))

(define-data-var proposal-bond-amount uint u100000)

(define-map proposals
  uint
  {
    id: uint,
    title: (string-ascii 100),
    description: (string-ascii 500),
    proposer: principal,
    start-block: uint,
    end-block: uint,
    yes-votes: uint,
    no-votes: uint,
    executed: bool,
    funding-amount: uint
  }
)

(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool, amount: uint }
)

(define-map member-voting-power
  principal
  uint
)

(define-public (initialize-dao)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (var-set dao-treasury u1000000)
    (map-set member-voting-power CONTRACT_OWNER u100)
    (ok true)
  )
)

(define-public (add-member (member principal) (voting-power uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (map-set member-voting-power member voting-power)
    (ok true)
  )
)

(define-public (create-proposal 
  (title (string-ascii 100))
  (description (string-ascii 500))
  (voting-period uint)
  (funding-amount uint)
)
  (let
    (
      (proposal-id (+ (var-get proposal-counter) u1))
      (current-block stacks-block-height)
      (end-block (+ current-block voting-period))
      (member-power (default-to u0 (map-get? member-voting-power tx-sender)))
    )
    (asserts! (> member-power u0) ERR_NOT_AUTHORIZED)
    (asserts! (> (len title) u0) ERR_EMPTY_TITLE)
    (asserts! (> (len description) u0) ERR_EMPTY_DESCRIPTION)
    (asserts! (>= voting-period MIN_VOTING_PERIOD) ERR_INVALID_VOTING_PERIOD)
    (asserts! (<= voting-period MAX_VOTING_PERIOD) ERR_INVALID_VOTING_PERIOD)
    
    (map-set proposals proposal-id {
      id: proposal-id,
      title: title,
      description: description,
      proposer: tx-sender,
      start-block: current-block,
      end-block: end-block,
      yes-votes: u0,
      no-votes: u0,
      executed: false,
      funding-amount: funding-amount
    })
    
    (var-set proposal-counter proposal-id)
    (ok proposal-id)
  )
)
(define-public (vote (proposal-id uint) (support bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
      (current-block stacks-block-height)
      (voter-power (default-to u0 (map-get? member-voting-power tx-sender)))
      (existing-vote (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
    )
    (asserts! (> voter-power u0) ERR_NOT_AUTHORIZED)
    (asserts! (<= current-block (get end-block proposal)) ERR_VOTING_ENDED)
    (asserts! (is-none existing-vote) ERR_ALREADY_VOTED)
    
    (map-set votes 
      { proposal-id: proposal-id, voter: tx-sender }
      { vote: support, amount: voter-power }
    )
    
    (if support
      (map-set proposals proposal-id 
        (merge proposal { yes-votes: (+ (get yes-votes proposal) voter-power) })
      )
      (map-set proposals proposal-id 
        (merge proposal { no-votes: (+ (get no-votes proposal) voter-power) })
      )
    )
    
    (ok true)
  )
)
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
      (current-block stacks-block-height)
      (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
      (yes-votes (get yes-votes proposal))
      (funding-amount (get funding-amount proposal))
      (current-treasury (var-get dao-treasury))
    )
    (asserts! (> current-block (get end-block proposal)) ERR_VOTING_NOT_ENDED)
    (asserts! (not (get executed proposal)) ERR_PROPOSAL_EXECUTED)
    (asserts! (>= total-votes QUORUM_THRESHOLD) ERR_INSUFFICIENT_VOTES)
    (asserts! (> yes-votes (get no-votes proposal)) ERR_INSUFFICIENT_VOTES)
    
    (map-set proposals proposal-id 
      (merge proposal { executed: true })
    )
    
    (if (> funding-amount u0)
      (begin
        (asserts! (>= current-treasury funding-amount) ERR_INSUFFICIENT_VOTES)
        (var-set dao-treasury (- current-treasury funding-amount))
        (try! (stx-transfer? funding-amount (as-contract tx-sender) (get proposer proposal)))
      )
      true
    )
    
    (ok true)
  )
)
(define-public (delegate-voting-power (delegate principal) (amount uint))
  (let
    (
      (current-power (default-to u0 (map-get? member-voting-power tx-sender)))
      (delegate-power (default-to u0 (map-get? member-voting-power delegate)))
    )
    (asserts! (>= current-power amount) ERR_NOT_AUTHORIZED)
    (asserts! (> amount u0) ERR_NOT_AUTHORIZED)
    
    (map-set member-voting-power tx-sender (- current-power amount))
    (map-set member-voting-power delegate (+ delegate-power amount))
    
    (ok true)
  )
)

(define-public (fund-dao)
  (let
    (
      (amount (stx-get-balance tx-sender))
    )
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set dao-treasury (+ (var-get dao-treasury) amount))
    (ok amount)
  )
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-voting-power (member principal))
  (default-to u0 (map-get? member-voting-power member))
)

(define-read-only (get-proposal-count)
  (var-get proposal-counter)
)

(define-read-only (get-dao-treasury)
  (var-get dao-treasury)
)

(define-read-only (is-voting-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (let
      (
        (current-block stacks-block-height)
        (end-block (get end-block proposal))
      )
      (<= current-block end-block)
    )
    false
  )
)

(define-read-only (get-proposal-status (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (let
      (
        (current-block stacks-block-height)
        (end-block (get end-block proposal))
        (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
        (yes-votes (get yes-votes proposal))
        (no-votes (get no-votes proposal))
      )
      {
        voting-active: (<= current-block end-block),
        executed: (get executed proposal),
        quorum-met: (>= total-votes QUORUM_THRESHOLD),
        passed: (> yes-votes no-votes),
        yes-votes: yes-votes,
        no-votes: no-votes,
        total-votes: total-votes
      }
    )
    {
      voting-active: false,
      executed: false,
      quorum-met: false,
      passed: false,
      yes-votes: u0,
      no-votes: u0,
      total-votes: u0
    }
  )
)
(define-read-only (can-execute (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (let
      (
        (current-block stacks-block-height)
        (end-block (get end-block proposal))
        (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
        (yes-votes (get yes-votes proposal))
        (no-votes (get no-votes proposal))
      )
      (and
        (> current-block end-block)
        (not (get executed proposal))
        (>= total-votes QUORUM_THRESHOLD)
        (> yes-votes no-votes)
      )
    )
    false
  )
)


(define-map proposal-bonds
  uint
  { proposer: principal, amount: uint, refunded: bool }
)

(define-public (set-proposal-bond (amount uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (asserts! (> amount u0) ERR_INVALID_BOND_AMOUNT)
    (var-set proposal-bond-amount amount)
    (ok true)
  )
)

(define-public (create-bonded-proposal 
  (title (string-ascii 100))
  (description (string-ascii 500))
  (voting-period uint)
  (funding-amount uint)
)
  (let
    (
      (proposal-id (+ (var-get proposal-counter) u1))
      (current-block stacks-block-height)
      (end-block (+ current-block voting-period))
      (member-power (default-to u0 (map-get? member-voting-power tx-sender)))
      (bond-amount (var-get proposal-bond-amount))
    )
    (asserts! (> member-power u0) ERR_NOT_AUTHORIZED)
    (asserts! (> (len title) u0) ERR_EMPTY_TITLE)
    (asserts! (> (len description) u0) ERR_EMPTY_DESCRIPTION)
    (asserts! (>= voting-period MIN_VOTING_PERIOD) ERR_INVALID_VOTING_PERIOD)
    (asserts! (<= voting-period MAX_VOTING_PERIOD) ERR_INVALID_VOTING_PERIOD)
    (asserts! (>= (stx-get-balance tx-sender) bond-amount) ERR_INSUFFICIENT_BOND)
    
    (try! (stx-transfer? bond-amount tx-sender (as-contract tx-sender)))
    
    (map-set proposals proposal-id {
      id: proposal-id,
      title: title,
      description: description,
      proposer: tx-sender,
      start-block: current-block,
      end-block: end-block,
      yes-votes: u0,
      no-votes: u0,
      executed: false,
      funding-amount: funding-amount
    })
    
    (map-set proposal-bonds proposal-id {
      proposer: tx-sender,
      amount: bond-amount,
      refunded: false
    })
    
    (var-set proposal-counter proposal-id)
    (ok proposal-id)
  )
)

(define-public (refund-or-forfeit-bond (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
      (bond-info (unwrap! (map-get? proposal-bonds proposal-id) ERR_PROPOSAL_NOT_FOUND))
      (current-block stacks-block-height)
      (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
      (yes-votes (get yes-votes proposal))
      (bond-amount (get amount bond-info))
      (proposer (get proposer bond-info))
    )
    (asserts! (> current-block (get end-block proposal)) ERR_VOTING_NOT_ENDED)
    (asserts! (not (get refunded bond-info)) ERR_PROPOSAL_EXECUTED)
    
    (map-set proposal-bonds proposal-id 
      (merge bond-info { refunded: true })
    )
    
    (if (and (>= total-votes QUORUM_THRESHOLD) (> yes-votes (get no-votes proposal)))
      (try! (as-contract (stx-transfer? bond-amount tx-sender proposer)))
      (var-set dao-treasury (+ (var-get dao-treasury) bond-amount))
    )
    
    (ok true)
  )
)

(define-read-only (get-proposal-bond)
  (var-get proposal-bond-amount)
)

(define-read-only (get-bond-info (proposal-id uint))
  (map-get? proposal-bonds proposal-id)
)
