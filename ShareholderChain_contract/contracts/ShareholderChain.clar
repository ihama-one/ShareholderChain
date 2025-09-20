
;; title: ShareholderChain
;; version: 1.0.0
;; summary: A decentralized platform for investor voting rights and proxy delegation
;; description: This contract manages shareholders, voting proposals, proxy delegation, and voting mechanisms

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_SHAREHOLDER (err u101))
(define-constant ERR_INVALID_SHARES (err u102))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u103))
(define-constant ERR_VOTING_CLOSED (err u104))
(define-constant ERR_ALREADY_VOTED (err u105))
(define-constant ERR_INVALID_PROXY (err u106))
(define-constant ERR_PROPOSAL_ACTIVE (err u107))
(define-constant ERR_INSUFFICIENT_SHARES (err u108))

;; data vars
;;
(define-data-var proposal-counter uint u0)
(define-data-var total-shares uint u0)

;; data maps
;;
;; Shareholder information
(define-map shareholders
  principal
  {
    shares: uint,
    joined-at: uint,
    active: bool
  }
)

;; Proxy delegation - maps delegator to delegate
(define-map proxy-delegates
  principal
  principal
)

;; Voting proposals
(define-map proposals
  uint
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    creator: principal,
    created-at: uint,
    voting-end: uint,
    yes-votes: uint,
    no-votes: uint,
    total-voting-power: uint,
    executed: bool,
    active: bool
  }
)

;; Track who voted on which proposal
(define-map votes
  {proposal-id: uint, voter: principal}
  {vote: bool, voting-power: uint, voted-at: uint}
)

;; public functions
;;

;; Register as a shareholder with initial shares
(define-public (register-shareholder (shares uint))
  (let
    (
      (current-shares (get-shareholder-shares tx-sender))
    )
    (asserts! (> shares u0) ERR_INVALID_SHARES)
    (map-set shareholders tx-sender {
      shares: (+ current-shares shares),
      joined-at: block-height,
      active: true
    })
    (var-set total-shares (+ (var-get total-shares) shares))
    (ok shares)
  )
)

;; Transfer shares between shareholders
(define-public (transfer-shares (to principal) (amount uint))
  (let
    (
      (sender-shares (get-shareholder-shares tx-sender))
      (receiver-shares (get-shareholder-shares to))
    )
    (asserts! (>= sender-shares amount) ERR_INSUFFICIENT_SHARES)
    (asserts! (> amount u0) ERR_INVALID_SHARES)

    ;; Update sender shares
    (map-set shareholders tx-sender {
      shares: (- sender-shares amount),
      joined-at: (default-to block-height (get joined-at (map-get? shareholders tx-sender))),
      active: (> (- sender-shares amount) u0)
    })

    ;; Update receiver shares (register if new)
    (map-set shareholders to {
      shares: (+ receiver-shares amount),
      joined-at: (default-to block-height (get joined-at (map-get? shareholders to))),
      active: true
    })

    (ok amount)
  )
)

;; Create a new voting proposal
(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500)) (voting-duration uint))
  (let
    (
      (proposal-id (+ (var-get proposal-counter) u1))
      (creator-shares (get-shareholder-shares tx-sender))
    )
    (asserts! (> creator-shares u0) ERR_NOT_SHAREHOLDER)
    (asserts! (> voting-duration u0) ERR_INVALID_SHARES)

    (map-set proposals proposal-id {
      title: title,
      description: description,
      creator: tx-sender,
      created-at: block-height,
      voting-end: (+ block-height voting-duration),
      yes-votes: u0,
      no-votes: u0,
      total-voting-power: u0,
      executed: false,
      active: true
    })

    (var-set proposal-counter proposal-id)
    (ok proposal-id)
  )
)

;; Delegate voting rights to another address
(define-public (delegate-voting-rights (delegate principal))
  (let
    (
      (delegator-shares (get-shareholder-shares tx-sender))
    )
    (asserts! (> delegator-shares u0) ERR_NOT_SHAREHOLDER)
    (asserts! (not (is-eq tx-sender delegate)) ERR_INVALID_PROXY)

    (map-set proxy-delegates tx-sender delegate)
    (ok delegate)
  )
)

;; Remove proxy delegation
(define-public (revoke-delegation)
  (let
    (
      (delegator-shares (get-shareholder-shares tx-sender))
    )
    (asserts! (> delegator-shares u0) ERR_NOT_SHAREHOLDER)
    (map-delete proxy-delegates tx-sender)
    (ok true)
  )
)

;; Vote on a proposal (supports proxy voting)
(define-public (vote-on-proposal (proposal-id uint) (vote bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
      (voting-power (get-effective-voting-power tx-sender))
      (has-voted (is-some (map-get? votes {proposal-id: proposal-id, voter: tx-sender})))
    )
    (asserts! (get active proposal) ERR_VOTING_CLOSED)
    (asserts! (<= block-height (get voting-end proposal)) ERR_VOTING_CLOSED)
    (asserts! (not has-voted) ERR_ALREADY_VOTED)
    (asserts! (> voting-power u0) ERR_NOT_SHAREHOLDER)

    ;; Record the vote
    (map-set votes {proposal-id: proposal-id, voter: tx-sender} {
      vote: vote,
      voting-power: voting-power,
      voted-at: block-height
    })

    ;; Update proposal vote counts
    (map-set proposals proposal-id (merge proposal {
      yes-votes: (if vote (+ (get yes-votes proposal) voting-power) (get yes-votes proposal)),
      no-votes: (if vote (get no-votes proposal) (+ (get no-votes proposal) voting-power)),
      total-voting-power: (+ (get total-voting-power proposal) voting-power)
    }))

    (ok voting-power)
  )
)

;; Close a proposal (can be called by anyone after voting period ends)
(define-public (close-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
    )
    (asserts! (get active proposal) ERR_VOTING_CLOSED)
    (asserts! (> block-height (get voting-end proposal)) ERR_PROPOSAL_ACTIVE)

    (map-set proposals proposal-id (merge proposal {active: false}))
    (ok true)
  )
)

;; read only functions
;;

;; Get shareholder information
(define-read-only (get-shareholder (shareholder principal))
  (map-get? shareholders shareholder)
)

;; Get shareholder shares (returns 0 if not a shareholder)
(define-read-only (get-shareholder-shares (shareholder principal))
  (default-to u0 (get shares (map-get? shareholders shareholder)))
)

;; Get proposal information
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get vote information for a specific voter and proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes {proposal-id: proposal-id, voter: voter})
)

;; Get current proxy delegate for a shareholder
(define-read-only (get-proxy-delegate (delegator principal))
  (map-get? proxy-delegates delegator)
)

;; Get effective voting power (own shares only for now - proxy aggregation simplified)
(define-read-only (get-effective-voting-power (voter principal))
  (get-shareholder-shares voter)
)

;; Get total shares in the system
(define-read-only (get-total-shares)
  (var-get total-shares)
)

;; Get current proposal counter
(define-read-only (get-proposal-counter)
  (var-get proposal-counter)
)

;; Check if proposal passed (more yes than no votes)
(define-read-only (proposal-passed (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (> (get yes-votes proposal) (get no-votes proposal))
    false
  )
)

;; Check if address has delegated their voting rights
(define-read-only (has-delegated (delegator principal))
  (is-some (map-get? proxy-delegates delegator))
)

;; private functions
;;

;; Helper function to validate proposal exists and is active
(define-private (is-proposal-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (and (get active proposal) (<= block-height (get voting-end proposal)))
    false
  )
)
