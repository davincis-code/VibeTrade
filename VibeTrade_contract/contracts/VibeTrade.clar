;; title: VibeTrade
;; version: 1.0.0
;; summary: Social sentiment oracle converting real-time sentiment data into tradeable synthetic instruments
;; description: This contract allows authorized oracles to submit sentiment data and enables users to trade
;; synthetic instruments based on social sentiment signals

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-oracle (err u101))
(define-constant err-invalid-sentiment (err u102))
(define-constant err-instrument-not-found (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-already-oracle (err u105))
(define-constant err-invalid-amount (err u106))
(define-constant err-position-not-found (err u107))

;; Sentiment score range: 0 (extremely negative) to 10000 (extremely positive)
;; 5000 represents neutral sentiment
(define-constant min-sentiment-score u0)
(define-constant max-sentiment-score u10000)
(define-constant neutral-sentiment u5000)

;; data vars
;;
(define-data-var instrument-nonce uint u0)
(define-data-var oracle-count uint u0)

;; data maps
;;

;; Authorized oracles who can submit sentiment data
(define-map oracles principal bool)

;; Sentiment data indexed by topic/ticker
(define-map sentiment-data
    { topic: (string-ascii 50) }
    {
        score: uint,
        sample-size: uint,
        last-updated: uint,
        oracle: principal
    }
)

;; Synthetic instruments based on sentiment
(define-map instruments
    { instrument-id: uint }
    {
        topic: (string-ascii 50),
        created-at: uint,
        base-sentiment: uint,
        total-volume: uint,
        active: bool
    }
)

;; User positions in sentiment instruments
(define-map positions
    { user: principal, instrument-id: uint }
    {
        amount: uint,
        entry-sentiment: uint,
        entry-block: uint
    }
)

;; User balances (simplified internal balance tracking)
(define-map balances principal uint)

;; Historical sentiment snapshots
(define-map sentiment-history
    { topic: (string-ascii 50), block-height: uint }
    { score: uint, sample-size: uint }
)

;; public functions
;;

;; Add a new oracle (owner only)
(define-public (add-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (map-get? oracles oracle)) err-already-oracle)
        (map-set oracles oracle true)
        (var-set oracle-count (+ (var-get oracle-count) u1))
        (ok true)
    )
)

;; Remove an oracle (owner only)
(define-public (remove-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-some (map-get? oracles oracle)) err-not-oracle)
        (map-delete oracles oracle)
        (var-set oracle-count (- (var-get oracle-count) u1))
        (ok true)
    )
)

;; Submit sentiment data (oracle only)
(define-public (submit-sentiment (topic (string-ascii 50)) (score uint) (sample-size uint))
    (begin
        (asserts! (is-oracle tx-sender) err-not-oracle)
        (asserts! (and (>= score min-sentiment-score) (<= score max-sentiment-score)) err-invalid-sentiment)

        ;; Update sentiment data
        (map-set sentiment-data
            { topic: topic }
            {
                score: score,
                sample-size: sample-size,
                last-updated: stacks-block-height,
                oracle: tx-sender
            }
        )

        ;; Store historical snapshot
        (map-set sentiment-history
            { topic: topic, block-height: stacks-block-height }
            { score: score, sample-size: sample-size }
        )

        (ok true)
    )
)

;; Create a new synthetic instrument based on a topic
(define-public (create-instrument (topic (string-ascii 50)))
    (let
        (
            (sentiment-info (unwrap! (map-get? sentiment-data { topic: topic }) err-instrument-not-found))
            (new-id (var-get instrument-nonce))
        )
        (map-set instruments
            { instrument-id: new-id }
            {
                topic: topic,
                created-at: stacks-block-height,
                base-sentiment: (get score sentiment-info),
                total-volume: u0,
                active: true
            }
        )
        (var-set instrument-nonce (+ new-id u1))
        (ok new-id)
    )
)

;; Open a position in a sentiment instrument
(define-public (open-position (instrument-id uint) (amount uint))
    (let
        (
            (instrument (unwrap! (map-get? instruments { instrument-id: instrument-id }) err-instrument-not-found))
            (sentiment-info (unwrap! (map-get? sentiment-data { topic: (get topic instrument) }) err-instrument-not-found))
            (user-balance (default-to u0 (map-get? balances tx-sender)))
            (existing-position (map-get? positions { user: tx-sender, instrument-id: instrument-id }))
        )
        (asserts! (get active instrument) err-instrument-not-found)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (>= user-balance amount) err-insufficient-balance)

        ;; Update user balance
        (map-set balances tx-sender (- user-balance amount))

        ;; Create or update position
        (match existing-position
            position
            (map-set positions
                { user: tx-sender, instrument-id: instrument-id }
                {
                    amount: (+ (get amount position) amount),
                    entry-sentiment: (get score sentiment-info),
                    entry-block: stacks-block-height
                }
            )
            (map-set positions
                { user: tx-sender, instrument-id: instrument-id }
                {
                    amount: amount,
                    entry-sentiment: (get score sentiment-info),
                    entry-block: stacks-block-height
                }
            )
        )

        ;; Update instrument volume
        (map-set instruments
            { instrument-id: instrument-id }
            (merge instrument { total-volume: (+ (get total-volume instrument) amount) })
        )

        (ok true)
    )
)

;; Close a position and calculate returns based on sentiment change
(define-public (close-position (instrument-id uint))
    (let
        (
            (position (unwrap! (map-get? positions { user: tx-sender, instrument-id: instrument-id }) err-position-not-found))
            (instrument (unwrap! (map-get? instruments { instrument-id: instrument-id }) err-instrument-not-found))
            (sentiment-info (unwrap! (map-get? sentiment-data { topic: (get topic instrument) }) err-instrument-not-found))
            (current-sentiment (get score sentiment-info))
            (entry-sentiment (get entry-sentiment position))
            (position-amount (get amount position))
            (sentiment-change (if (> current-sentiment entry-sentiment)
                (- current-sentiment entry-sentiment)
                u0))
            (return-multiplier (+ u100 (/ sentiment-change u100))) ;; 1% gain per 100 sentiment points
            (payout (/ (* position-amount return-multiplier) u100))
            (user-balance (default-to u0 (map-get? balances tx-sender)))
        )
        ;; Update user balance with payout
        (map-set balances tx-sender (+ user-balance payout))

        ;; Remove position
        (map-delete positions { user: tx-sender, instrument-id: instrument-id })

        ;; Update instrument volume
        (map-set instruments
            { instrument-id: instrument-id }
            (merge instrument { total-volume: (- (get total-volume instrument) position-amount) })
        )

        (ok payout)
    )
)

;; Deposit funds into the contract
(define-public (deposit (amount uint))
    (let
        (
            (current-balance (default-to u0 (map-get? balances tx-sender)))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (map-set balances tx-sender (+ current-balance amount))
        (ok true)
    )
)

;; Withdraw funds from the contract
(define-public (withdraw (amount uint))
    (let
        (
            (current-balance (default-to u0 (map-get? balances tx-sender)))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (>= current-balance amount) err-insufficient-balance)
        (map-set balances tx-sender (- current-balance amount))
        (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
        (ok true)
    )
)

;; Deactivate an instrument (owner only)
(define-public (deactivate-instrument (instrument-id uint))
    (let
        (
            (instrument (unwrap! (map-get? instruments { instrument-id: instrument-id }) err-instrument-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set instruments
            { instrument-id: instrument-id }
            (merge instrument { active: false })
        )
        (ok true)
    )
)

;; read only functions
;;

;; Check if an address is an authorized oracle
(define-read-only (is-oracle (address principal))
    (default-to false (map-get? oracles address))
)

;; Get sentiment data for a topic
(define-read-only (get-sentiment (topic (string-ascii 50)))
    (map-get? sentiment-data { topic: topic })
)

;; Get instrument details
(define-read-only (get-instrument (instrument-id uint))
    (map-get? instruments { instrument-id: instrument-id })
)

;; Get user position
(define-read-only (get-position (user principal) (instrument-id uint))
    (map-get? positions { user: user, instrument-id: instrument-id })
)

;; Get user balance
(define-read-only (get-balance (user principal))
    (default-to u0 (map-get? balances user))
)

;; Get historical sentiment data
(define-read-only (get-sentiment-history (topic (string-ascii 50)) (height uint))
    (map-get? sentiment-history { topic: topic, block-height: height })
)

;; Calculate current position value based on sentiment change
(define-read-only (calculate-position-value (user principal) (instrument-id uint))
    (match (map-get? positions { user: user, instrument-id: instrument-id })
        position
        (match (map-get? instruments { instrument-id: instrument-id })
            instrument
            (match (map-get? sentiment-data { topic: (get topic instrument) })
                sentiment-info
                (let
                    (
                        (current-sentiment (get score sentiment-info))
                        (entry-sentiment (get entry-sentiment position))
                        (position-amount (get amount position))
                        (sentiment-change (if (> current-sentiment entry-sentiment)
                            (- current-sentiment entry-sentiment)
                            u0))
                        (return-multiplier (+ u100 (/ sentiment-change u100)))
                        (current-value (/ (* position-amount return-multiplier) u100))
                    )
                    (ok current-value)
                )
                err-instrument-not-found
            )
            err-instrument-not-found
        )
        err-position-not-found
    )
)

;; Get total number of oracles
(define-read-only (get-oracle-count)
    (var-get oracle-count)
)

;; Get total number of instruments created
(define-read-only (get-instrument-count)
    (var-get instrument-nonce)
)

;; private functions
;;
