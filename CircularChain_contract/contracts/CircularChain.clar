;; CircularChain - Circular Economy Governance Protocol
;; A decentralized platform for collective voting on regenerative programs
;; with tokenized incentives and impact verification oracles

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-voted (err u103))
(define-constant err-proposal-ended (err u104))
(define-constant err-proposal-active (err u105))
(define-constant err-insufficient-balance (err u106))
(define-constant err-oracle-not-authorized (err u107))
(define-constant err-invalid-amount (err u108))
(define-constant err-proposal-not-passed (err u109))

;; Token name and supply
(define-fungible-token circular-token u1000000000) ;; 1 billion tokens with 6 decimals

;; Data Variables
(define-data-var token-name (string-ascii 32) "CircularChain Token")
(define-data-var token-symbol (string-ascii 10) "CIRC")
(define-data-var token-decimals uint u6)
(define-data-var proposal-count uint u0)
(define-data-var min-proposal-threshold uint u1000000) ;; 1 CIRC token minimum

;; Data Maps

;; Proposals for regenerative programs
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-utf8 256),
        description: (string-utf8 1024),
        category: (string-ascii 32), ;; "regenerative", "earth-positive", "circular-economy"
        funding-amount: uint,
        votes-for: uint,
        votes-against: uint,
        start-block: uint,
        end-block: uint,
        executed: bool,
        passed: bool,
        impact-verified: bool
    }
)

;; Track user votes on proposals
(define-map votes
    { proposal-id: uint, voter: principal }
    { vote: bool, weight: uint }
)

;; Authorized impact verification oracles
(define-map oracles
    principal
    { authorized: bool, reputation: uint }
)

;; Impact verification records
(define-map impact-verifications
    uint ;; proposal-id
    {
        oracle: principal,
        impact-score: uint, ;; 0-100
        verified-at: uint,
        verification-data: (string-utf8 512)
    }
)

;; User reputation and participation
(define-map user-stats
    principal
    {
        proposals-created: uint,
        votes-cast: uint,
        reputation: uint,
        tokens-staked: uint
    }
)

;; Token Functions (SIP-010 compatible)

(define-read-only (get-name)
    (ok (var-get token-name))
)

(define-read-only (get-symbol)
    (ok (var-get token-symbol))
)

(define-read-only (get-decimals)
    (ok (var-get token-decimals))
)

(define-read-only (get-balance (account principal))
    (ok (ft-get-balance circular-token account))
)

(define-read-only (get-total-supply)
    (ok (ft-get-supply circular-token))
)

(define-read-only (get-token-uri)
    (ok none)
)

(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
    (begin
        (asserts! (is-eq tx-sender sender) err-unauthorized)
        (asserts! (> amount u0) err-invalid-amount)
        (try! (ft-transfer? circular-token amount sender recipient))
        (match memo to-print (print to-print) 0x)
        (ok true)
    )
)

;; Mint tokens (only contract owner)
(define-public (mint (amount uint) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ft-mint? circular-token amount recipient)
    )
)

;; Governance Functions

;; Create a new proposal for regenerative programs
(define-public (create-proposal
    (title (string-utf8 256))
    (description (string-utf8 1024))
    (category (string-ascii 32))
    (funding-amount uint)
    (duration uint))
    (let
        (
            (proposal-id (+ (var-get proposal-count) u1))
            (proposer-balance (ft-get-balance circular-token tx-sender))
        )
        ;; Check proposer has minimum tokens
        (asserts! (>= proposer-balance (var-get min-proposal-threshold)) err-insufficient-balance)

        ;; Create the proposal
        (map-set proposals proposal-id
            {
                proposer: tx-sender,
                title: title,
                description: description,
                category: category,
                funding-amount: funding-amount,
                votes-for: u0,
                votes-against: u0,
                start-block: stacks-block-height,
                end-block: (+ stacks-block-height duration),
                executed: false,
                passed: false,
                impact-verified: false
            }
        )

        ;; Update user stats
        (update-user-stat tx-sender "proposals-created")

        ;; Increment proposal count
        (var-set proposal-count proposal-id)

        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (voter-balance (ft-get-balance circular-token tx-sender))
            (vote-weight voter-balance) ;; 1 token = 1 vote
        )
        ;; Check proposal is active
        (asserts! (< stacks-block-height (get end-block proposal)) err-proposal-ended)

        ;; Check user hasn't voted
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) err-already-voted)

        ;; Check user has tokens
        (asserts! (> voter-balance u0) err-insufficient-balance)

        ;; Record the vote
        (map-set votes
            { proposal-id: proposal-id, voter: tx-sender }
            { vote: vote-for, weight: vote-weight }
        )

        ;; Update proposal vote counts
        (map-set proposals proposal-id
            (merge proposal {
                votes-for: (if vote-for
                    (+ (get votes-for proposal) vote-weight)
                    (get votes-for proposal)),
                votes-against: (if vote-for
                    (get votes-against proposal)
                    (+ (get votes-against proposal) vote-weight))
            })
        )

        ;; Update user stats
        (update-user-stat tx-sender "votes-cast")

        (ok true)
    )
)

;; Finalize proposal after voting period
(define-public (finalize-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
        )
        ;; Check voting period has ended
        (asserts! (>= stacks-block-height (get end-block proposal)) err-proposal-active)

        ;; Check not already executed
        (asserts! (not (get executed proposal)) err-proposal-active)

        ;; Determine if proposal passed (simple majority)
        (let
            (
                (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
                (passed (> (get votes-for proposal) (get votes-against proposal)))
            )
            (map-set proposals proposal-id
                (merge proposal {
                    executed: true,
                    passed: passed
                })
            )

            ;; Reward proposer if passed
            (if passed
                (try! (ft-mint? circular-token u100000 (get proposer proposal))) ;; 0.1 CIRC reward
                true
            )

            (ok passed)
        )
    )
)

;; Oracle Functions

;; Authorize an oracle (only owner)
(define-public (authorize-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set oracles oracle { authorized: true, reputation: u100 }))
    )
)

;; Revoke oracle authorization (only owner)
(define-public (revoke-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set oracles oracle { authorized: false, reputation: u0 }))
    )
)

;; Submit impact verification
(define-public (verify-impact
    (proposal-id uint)
    (impact-score uint)
    (verification-data (string-utf8 512)))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
            (oracle-info (unwrap! (map-get? oracles tx-sender) err-oracle-not-authorized))
        )
        ;; Check oracle is authorized
        (asserts! (get authorized oracle-info) err-oracle-not-authorized)

        ;; Check proposal passed
        (asserts! (get passed proposal) err-proposal-not-passed)

        ;; Check proposal was executed
        (asserts! (get executed proposal) err-not-found)

        ;; Record verification
        (map-set impact-verifications proposal-id
            {
                oracle: tx-sender,
                impact-score: impact-score,
                verified-at: stacks-block-height,
                verification-data: verification-data
            }
        )

        ;; Mark proposal as verified
        (map-set proposals proposal-id
            (merge proposal { impact-verified: true })
        )

        ;; Reward oracle for verification
        (try! (ft-mint? circular-token u50000 tx-sender)) ;; 0.05 CIRC reward

        ;; Distribute rewards based on impact score
        (if (>= impact-score u80)
            (try! (ft-mint? circular-token u200000 (get proposer proposal))) ;; High impact bonus
            (if (>= impact-score u50)
                (try! (ft-mint? circular-token u100000 (get proposer proposal))) ;; Medium impact bonus
                true
            )
        )

        (ok true)
    )
)

;; Read-only Functions

(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-oracle-info (oracle principal))
    (map-get? oracles oracle)
)

(define-read-only (get-impact-verification (proposal-id uint))
    (map-get? impact-verifications proposal-id)
)

(define-read-only (get-user-stats (user principal))
    (default-to
        { proposals-created: u0, votes-cast: u0, reputation: u100, tokens-staked: u0 }
        (map-get? user-stats user)
    )
)

(define-read-only (get-proposal-count)
    (var-get proposal-count)
)

(define-read-only (is-proposal-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (and
            (< stacks-block-height (get end-block proposal))
            (not (get executed proposal))
        )
        false
    )
)

;; Private Functions

(define-private (update-user-stat (user principal) (stat-type (string-ascii 32)))
    (let
        (
            (current-stats (get-user-stats user))
        )
        (map-set user-stats user
            (if (is-eq stat-type "proposals-created")
                (merge current-stats { proposals-created: (+ (get proposals-created current-stats) u1) })
                (if (is-eq stat-type "votes-cast")
                    (merge current-stats {
                        votes-cast: (+ (get votes-cast current-stats) u1),
                        reputation: (+ (get reputation current-stats) u1)
                    })
                    current-stats
                )
            )
        )
    )
)

;; Initialize contract
(begin
    ;; Mint initial supply to contract owner
    (try! (ft-mint? circular-token u1000000000 contract-owner))

    ;; Authorize contract owner as first oracle
    (map-set oracles contract-owner { authorized: true, reputation: u100 })
)
