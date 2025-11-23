;; Beacon - Bitcoin-Powered Protocol for Decentralized Resource Distribution and Community Building
;; A smart contract for transparent resource allocation with proposal tracking and collective governance

;; Constants
(define-constant BEACON-ADMIN tx-sender)
(define-constant VOTING-PERIOD u1008) ;; ~7 days in blocks
(define-constant MIN-VOTER-BALANCE u1000000) ;; Minimum tokens to submit resource proposal
(define-constant ERR-PERMISSION-DENIED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-VOTING-EXPIRED (err u102))
(define-constant ERR-VOTER-ALREADY-PARTICIPATED (err u103))
(define-constant ERR-INSUFFICIENT-VOTER-BALANCE (err u104))
(define-constant ERR-INVALID-PROPOSAL-CATEGORY (err u105))

;; Data Maps
(define-map resource-proposals
  { proposal-id: uint }
  {
    creator: principal,
    proposal-name: (string-ascii 256),
    proposal-summary: (string-ascii 1024),
    votes-for: uint,
    votes-against: uint,
    submitted-at: uint,
    expires-at: uint,
    proposal-status: (string-ascii 16),
    proposal-category: (string-ascii 32),
    metadata: (optional (buff 256))
  }
)

(define-map voter-participation
  { proposal-id: uint, voter: principal }
  { vote-type: (string-ascii 8), vote-weight: uint }
)

(define-map voter-balances
  { voter: principal }
  { balance-amount: uint, balance-height: uint }
)

(define-map resource-treasury
  { treasury-holder: principal }
  { treasury-balance: uint }
)

;; Data Variables
(define-data-var proposal-counter uint u0)
(define-data-var total-locked-amount uint u0)

;; Get next proposal identifier
(define-private (get-next-proposal-id)
  (let ((counter (var-get proposal-counter)))
    (var-set proposal-counter (+ counter u1))
    counter
  )
)

;; Submit a new resource proposal
(define-public (submit-resource-proposal (name (string-ascii 256)) (summary (string-ascii 1024)) (category (string-ascii 32)))
  (let (
    (creator-balance (default-to u0 (get balance-amount (map-get? voter-balances { voter: tx-sender }))))
    (pid (get-next-proposal-id))
    (expiry-time (+ burn-block-height VOTING-PERIOD))
  )
    (asserts! (>= creator-balance MIN-VOTER-BALANCE) ERR-INSUFFICIENT-VOTER-BALANCE)
    (asserts! (or (is-eq category "community-grant") (is-eq category "development-fund") (is-eq category "ecosystem-support")) ERR-INVALID-PROPOSAL-CATEGORY)
    (map-insert resource-proposals
      { proposal-id: pid }
      {
        creator: tx-sender,
        proposal-name: name,
        proposal-summary: summary,
        votes-for: u0,
        votes-against: u0,
        submitted-at: burn-block-height,
        expires-at: expiry-time,
        proposal-status: "open",
        proposal-category: category,
        metadata: none
      }
    )
    (ok pid)
  )
)

;; Register voter balance
(define-public (register-voter-balance (amount uint))
  (let ((current-balance (default-to u0 (get balance-amount (map-get? voter-balances { voter: tx-sender })))))
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set voter-balances
      { voter: tx-sender }
      { balance-amount: (+ current-balance amount), balance-height: burn-block-height }
    )
    (var-set total-locked-amount (+ (var-get total-locked-amount) amount))
    (ok true)
  )
)

;; Participate in a resource proposal
(define-public (participate-in-proposal (proposal-id uint) (vote-type (string-ascii 8)))
  (let (
    (proposal (unwrap! (map-get? resource-proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
    (voter-balance (default-to u0 (get balance-amount (map-get? voter-balances { voter: tx-sender }))))
    (prior-participation (map-get? voter-participation { proposal-id: proposal-id, voter: tx-sender }))
  )
    (asserts! (is-eq (get proposal-status proposal) "open") ERR-VOTING-EXPIRED)
    (asserts! (< burn-block-height (get expires-at proposal)) ERR-VOTING-EXPIRED)
    (asserts! (is-none prior-participation) ERR-VOTER-ALREADY-PARTICIPATED)
    (asserts! (> voter-balance u0) ERR-INSUFFICIENT-VOTER-BALANCE)
    (asserts! (or (is-eq vote-type "endorse") (is-eq vote-type "reject")) ERR-PROPOSAL-NOT-FOUND)
    
    (if (is-eq vote-type "endorse")
      (map-set resource-proposals
        { proposal-id: proposal-id }
        (merge proposal { votes-for: (+ (get votes-for proposal) voter-balance) })
      )
      (map-set resource-proposals
        { proposal-id: proposal-id }
        (merge proposal { votes-against: (+ (get votes-against proposal) voter-balance) })
      )
    )
    
    (map-insert voter-participation
      { proposal-id: proposal-id, voter: tx-sender }
      { vote-type: vote-type, vote-weight: voter-balance }
    )
    (ok true)
  )
)

;; Conclude resource proposal voting
(define-public (conclude-proposal-voting (proposal-id uint))
  (let ((proposal (unwrap! (map-get? resource-proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND)))
    (asserts! (>= burn-block-height (get expires-at proposal)) ERR-VOTING-EXPIRED)
    (asserts! (is-eq (get proposal-status proposal) "open") ERR-PROPOSAL-NOT-FOUND)
    
    (if (> (get votes-for proposal) (get votes-against proposal))
      (map-set resource-proposals
        { proposal-id: proposal-id }
        (merge proposal { proposal-status: "approved" })
      )
      (map-set resource-proposals
        { proposal-id: proposal-id }
        (merge proposal { proposal-status: "denied" })
      )
    )
    (ok true)
  )
)

;; Deregister voter balance
(define-public (deregister-voter-balance (amount uint))
  (let ((balance-record (unwrap! (map-get? voter-balances { voter: tx-sender }) ERR-INSUFFICIENT-VOTER-BALANCE)))
    (asserts! (>= (get balance-amount balance-record) amount) ERR-INSUFFICIENT-VOTER-BALANCE)
    (try! (stx-transfer? amount (as-contract tx-sender) tx-sender))
    (map-set voter-balances
      { voter: tx-sender }
      { balance-amount: (- (get balance-amount balance-record) amount), balance-height: (get balance-height balance-record) }
    )
    (var-set total-locked-amount (- (var-get total-locked-amount) amount))
    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-proposal-details (proposal-id uint))
  (map-get? resource-proposals { proposal-id: proposal-id })
)

(define-read-only (get-voter-participation (proposal-id uint) (voter principal))
  (map-get? voter-participation { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-voter-balance (voter principal))
  (map-get? voter-balances { voter: voter })
)

(define-read-only (get-total-locked)
  (var-get total-locked-amount)
)

(define-read-only (get-total-proposals)
  (var-get proposal-counter)
)