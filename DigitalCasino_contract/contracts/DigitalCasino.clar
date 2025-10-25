;; title: DigitalCasino
;; version: 1.0.0
;; summary: A blockchain-based gambling platform with automated revenue sharing
;; description: This contract implements a digital casino with multiple gambling zones,
;; automated payouts, and revenue sharing between house and players.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-insufficient-funds (err u101))
(define-constant err-invalid-bet (err u102))
(define-constant err-game-not-found (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-invalid-parameters (err u105))
(define-constant err-transfer-failed (err u106))

;; House edge percentage (5% = 500 basis points out of 10000)
(define-constant house-edge u500)
(define-constant basis-points u10000)

;; Minimum and maximum bet amounts (in microSTX)
(define-constant min-bet u1000000) ;; 1 STX
(define-constant max-bet u100000000) ;; 100 STX

;; Data Variables
(define-data-var casino-active bool true)
(define-data-var total-house-earnings uint u0)
(define-data-var total-player-winnings uint u0)
(define-data-var total-games-played uint u0)

;; Data Maps

;; Gambling zones/games available
(define-map games
    { game-id: uint }
    {
        name: (string-ascii 50),
        multiplier: uint, ;; In basis points (e.g., 20000 = 2x payout)
        active: bool,
        total-bets: uint,
        total-payout: uint
    }
)

;; Player statistics
(define-map player-stats
    { player: principal }
    {
        total-wagered: uint,
        total-won: uint,
        total-lost: uint,
        games-played: uint
    }
)

;; Revenue sharing ledger - tracks how much each stakeholder can withdraw
(define-map revenue-shares
    { recipient: principal }
    { balance: uint }
)

;; Game outcomes (for transparency and verification)
(define-map game-history
    { game-number: uint }
    {
        player: principal,
        game-id: uint,
        bet-amount: uint,
        won: bool,
        payout: uint,
        block-height: uint
    }
)

;; Private Functions

;; Generate pseudo-random outcome based on block hash and tx-sender
(define-private (get-random-number (max-value uint))
    (let
        (
            ;; Combine burn block height, tx-sender for randomness
            (hash-input (concat (unwrap-panic (to-consensus-buff? burn-block-height))
                               (unwrap-panic (to-consensus-buff? tx-sender))))
            (hash-result (sha256 hash-input))
            (random-seed (buff32-to-uint hash-result))
        )
        (mod random-seed max-value)
    )
)

;; Convert buffer to uint (helper for randomness)
(define-private (buff32-to-uint (input (buff 32)))
    (let
        (
            (byte1 (unwrap-panic (element-at input u0)))
            (byte2 (unwrap-panic (element-at input u1)))
            (byte3 (unwrap-panic (element-at input u2)))
            (byte4 (unwrap-panic (element-at input u3)))
        )
        (+
            (* (buff-to-uint byte1) u16777216)
            (* (buff-to-uint byte2) u65536)
            (* (buff-to-uint byte3) u256)
            (buff-to-uint byte4)
        )
    )
)

(define-private (buff-to-uint (byte (buff 1)))
    (unwrap-panic (index-of 0x000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f404142434445464748494a4b4c4d4e4f505152535455565758595a5b5c5d5e5f606162636465666768696a6b6c6d6e6f707172737475767778797a7b7c7d7e7f808182838485868788898a8b8c8d8e8f909192939495969798999a9b9c9d9e9fa0a1a2a3a4a5a6a7a8a9aaabacadaeafb0b1b2b3b4b5b6b7b8b9babbbcbdbebfc0c1c2c3c4c5c6c7c8c9cacbcccdcecfd0d1d2d3d4d5d6d7d8d9dadbdcdddedfe0e1e2e3e4e5e6e7e8e9eaebecedeeeff0f1f2f3f4f5f6f7f8f9fafbfcfdfeff byte))
)

;; Calculate house cut from bet
(define-private (calculate-house-cut (amount uint))
    (/ (* amount house-edge) basis-points)
)

;; Update player statistics
(define-private (update-player-stats (player principal) (bet-amount uint) (won bool) (payout uint))
    (let
        (
            (current-stats (default-to
                { total-wagered: u0, total-won: u0, total-lost: u0, games-played: u0 }
                (map-get? player-stats { player: player })
            ))
        )
        (map-set player-stats
            { player: player }
            {
                total-wagered: (+ (get total-wagered current-stats) bet-amount),
                total-won: (if won (+ (get total-won current-stats) payout) (get total-won current-stats)),
                total-lost: (if won (get total-lost current-stats) (+ (get total-lost current-stats) bet-amount)),
                games-played: (+ (get games-played current-stats) u1)
            }
        )
    )
)

;; Record game outcome
(define-private (record-game (player principal) (game-id uint) (bet-amount uint) (won bool) (payout uint))
    (let
        (
            (game-number (var-get total-games-played))
        )
        (map-set game-history
            { game-number: game-number }
            {
                player: player,
                game-id: game-id,
                bet-amount: bet-amount,
                won: won,
                payout: payout,
                block-height: burn-block-height
            }
        )
        (var-set total-games-played (+ game-number u1))
    )
)

;; Add to revenue share balance
(define-private (add-revenue-share (recipient principal) (amount uint))
    (let
        (
            (current-balance (default-to { balance: u0 } (map-get? revenue-shares { recipient: recipient })))
        )
        (map-set revenue-shares
            { recipient: recipient }
            { balance: (+ (get balance current-balance) amount) }
        )
    )
)

;; Public Functions

;; Initialize a new game/gambling zone
(define-public (create-game (game-id uint) (name (string-ascii 50)) (multiplier uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (map-get? games { game-id: game-id })) err-already-exists)
        (asserts! (> multiplier u0) err-invalid-parameters)
        (ok (map-set games
            { game-id: game-id }
            {
                name: name,
                multiplier: multiplier,
                active: true,
                total-bets: u0,
                total-payout: u0
            }
        ))
    )
)

;; Toggle game active status
(define-public (toggle-game (game-id uint) (active bool))
    (let
        (
            (game (unwrap! (map-get? games { game-id: game-id }) err-game-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set games
            { game-id: game-id }
            (merge game { active: active })
        ))
    )
)

;; Main betting function - plays a game
(define-public (place-bet (game-id uint) (bet-amount uint))
    (let
        (
            (game (unwrap! (map-get? games { game-id: game-id }) err-game-not-found))
            (player tx-sender)
            (random-value (get-random-number u100))
            ;; Win if random number is less than 50 (50% chance)
            (won (< random-value u50))
            (house-cut (calculate-house-cut bet-amount))
            (net-bet (- bet-amount house-cut))
            (potential-payout (/ (* net-bet (get multiplier game)) basis-points))
            (actual-payout (if won potential-payout u0))
        )
        ;; Validations
        (asserts! (var-get casino-active) err-invalid-parameters)
        (asserts! (get active game) err-game-not-found)
        (asserts! (>= bet-amount min-bet) err-invalid-bet)
        (asserts! (<= bet-amount max-bet) err-invalid-bet)

        ;; Transfer bet amount to contract
        (unwrap! (stx-transfer? bet-amount player (as-contract tx-sender)) err-transfer-failed)

        ;; Update house earnings
        (var-set total-house-earnings (+ (var-get total-house-earnings) house-cut))
        (add-revenue-share contract-owner house-cut)

        ;; If player won, transfer payout
        (if won
            (begin
                (unwrap! (as-contract (stx-transfer? actual-payout tx-sender player)) err-transfer-failed)
                (var-set total-player-winnings (+ (var-get total-player-winnings) actual-payout))
            )
            true
        )

        ;; Update game statistics
        (map-set games
            { game-id: game-id }
            (merge game {
                total-bets: (+ (get total-bets game) u1),
                total-payout: (+ (get total-payout game) actual-payout)
            })
        )

        ;; Update player stats
        (update-player-stats player bet-amount won actual-payout)

        ;; Record game outcome
        (record-game player game-id bet-amount won actual-payout)

        (ok { won: won, payout: actual-payout, random-value: random-value })
    )
)

;; Withdraw revenue share
(define-public (withdraw-revenue)
    (let
        (
            (recipient tx-sender)
            (share-data (unwrap! (map-get? revenue-shares { recipient: recipient }) err-insufficient-funds))
            (amount (get balance share-data))
        )
        (asserts! (> amount u0) err-insufficient-funds)

        ;; Reset balance
        (map-set revenue-shares
            { recipient: recipient }
            { balance: u0 }
        )

        ;; Transfer funds
        (unwrap! (as-contract (stx-transfer? amount tx-sender recipient)) err-transfer-failed)

        (ok amount)
    )
)

;; Owner function to toggle casino active status
(define-public (set-casino-active (active bool))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set casino-active active))
    )
)

;; Owner function to fund the casino (add liquidity for payouts)
(define-public (fund-casino (amount uint))
    (begin
        (unwrap! (stx-transfer? amount tx-sender (as-contract tx-sender)) err-transfer-failed)
        (ok amount)
    )
)

;; Read-only Functions

;; Get game details
(define-read-only (get-game (game-id uint))
    (map-get? games { game-id: game-id })
)

;; Get player statistics
(define-read-only (get-player-stats (player principal))
    (map-get? player-stats { player: player })
)

;; Get revenue share balance
(define-read-only (get-revenue-share (recipient principal))
    (map-get? revenue-shares { recipient: recipient })
)

;; Get game history entry
(define-read-only (get-game-history (game-number uint))
    (map-get? game-history { game-number: game-number })
)

;; Get casino status
(define-read-only (get-casino-status)
    {
        active: (var-get casino-active),
        total-house-earnings: (var-get total-house-earnings),
        total-player-winnings: (var-get total-player-winnings),
        total-games-played: (var-get total-games-played),
        contract-balance: (stx-get-balance (as-contract tx-sender))
    }
)

;; Get contract owner
(define-read-only (get-owner)
    contract-owner
)

;; Check if casino is active
(define-read-only (is-casino-active)
    (var-get casino-active)
)
