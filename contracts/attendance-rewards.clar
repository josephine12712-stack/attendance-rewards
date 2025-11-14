;; Student Attendance Reward System
;; A blockchain-based platform that motivates students through token incentives

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-student-exists (err u102))
(define-constant err-student-not-found (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-already-marked (err u106))
(define-constant err-system-paused (err u107))
(define-constant err-invalid-student-id (err u108))
(define-constant err-transfer-failed (err u109))
(define-constant err-invalid-streak (err u110))
(define-constant err-no-rewards-available (err u111))
(define-constant err-redemption-limit (err u112))

;; Data Variables
(define-data-var base-attendance-reward uint u10)
(define-data-var streak-bonus-rate uint u2)
(define-data-var perfect-attendance-bonus uint u50)
(define-data-var min-redemption-amount uint u10)
(define-data-var max-redemption-amount uint u1000)
(define-data-var system-paused bool false)
(define-data-var total-students uint u0)
(define-data-var total-tokens-distributed uint u0)
(define-data-var total-tokens-redeemed uint u0)
(define-data-var attendance-records-count uint u0)
(define-data-var current-day uint u0)

;; Data Maps
(define-map students
  { student-id: uint }
  {
    name: (string-ascii 100),
    total-attendance: uint,
    current-streak: uint,
    token-balance: uint,
    total-earned: uint,
    total-redeemed: uint,
    registered-at: uint,
    last-attendance-day: uint,
    is-active: bool
  }
)

(define-map attendance-log
  { student-id: uint, record-id: uint }
  {
    attendance-date: uint,
    reward-amount: uint,
    streak-at-time: uint,
    day: uint
  }
)

(define-map student-attendance-count
  { student-id: uint }
  { count: uint }
)

(define-map redemption-history
  { student-id: uint, redemption-id: uint }
  {
    amount: uint,
    description: (string-ascii 200),
    redeemed-at: uint,
    day: uint
  }
)

(define-map student-redemption-count
  { student-id: uint }
  { count: uint }
)

(define-map admins
  { admin: principal }
  { authorized: bool }
)

(define-map daily-attendance-check
  { student-id: uint, date: uint }
  { marked: bool }
)

;; Private Functions
(define-private (is-admin (caller principal))
  (or 
    (is-eq caller contract-owner)
    (default-to false (get authorized (map-get? admins { admin: caller })))
  )
)

(define-private (calculate-streak-bonus (streak uint))
  (let
    (
      (bonus-rate (var-get streak-bonus-rate))
      (base-reward (var-get base-attendance-reward))
    )
    (if (>= streak u7)
      (* base-reward bonus-rate)
      u0
    )
  )
)

(define-private (calculate-attendance-reward (streak uint))
  (let
    (
      (base (var-get base-attendance-reward))
      (streak-bonus (calculate-streak-bonus streak))
    )
    (+ base streak-bonus)
  )
)

(define-private (get-current-date)
  (var-get current-day)
)

(define-private (increment-attendance-count (student-id uint))
  (let
    (
      (current-count (default-to u0 (get count (map-get? student-attendance-count { student-id: student-id }))))
    )
    (map-set student-attendance-count
      { student-id: student-id }
      { count: (+ current-count u1) }
    )
    (+ current-count u1)
  )
)

(define-private (increment-redemption-count (student-id uint))
  (let
    (
      (current-count (default-to u0 (get count (map-get? student-redemption-count { student-id: student-id }))))
    )
    (map-set student-redemption-count
      { student-id: student-id }
      { count: (+ current-count u1) }
    )
    (+ current-count u1)
  )
)

;; Public Functions

;; Admin: advance the day counter (must be monotonic)
(define-public (advance-day (new-day uint))
  (begin
    (asserts! (is-admin tx-sender) err-not-authorized)
    (asserts! (> new-day (var-get current-day)) err-invalid-amount)
    (var-set current-day new-day)
    (ok (var-get current-day))
  )
)

;; Register a new student
(define-public (register-student (student-id uint) (student-name (string-ascii 100)))
  (begin
    (asserts! (not (var-get system-paused)) err-system-paused)
    (asserts! (is-admin tx-sender) err-not-authorized)
    (asserts! (> student-id u0) err-invalid-student-id)
    (asserts! (is-none (map-get? students { student-id: student-id })) err-student-exists)
    
    (map-set students
      { student-id: student-id }
      {
        name: student-name,
        total-attendance: u0,
        current-streak: u0,
        token-balance: u0,
        total-earned: u0,
        total-redeemed: u0,
        registered-at: (var-get current-day),
        last-attendance-day: u0,
        is-active: true
      }
    )
    
    (var-set total-students (+ (var-get total-students) u1))
    (ok true)
  )
)

;; Mark student attendance
(define-public (mark-attendance (student-id uint))
  (let
    (
      (student (unwrap! (map-get? students { student-id: student-id }) err-student-not-found))
      (current-date (get-current-date))
      (already-marked (default-to false (get marked (map-get? daily-attendance-check { student-id: student-id, date: current-date }))))
      (last-day (get last-attendance-day student))
      (days-since-last (if (> last-day u0) (- current-date last-day) u999))
      (new-streak (if (and (> last-day u0) (<= days-since-last u1)) 
                    (+ (get current-streak student) u1)
                    u1))
      (reward-amount (calculate-attendance-reward new-streak))
      (record-id (increment-attendance-count student-id))
    )
    (asserts! (not (var-get system-paused)) err-system-paused)
    (asserts! (is-admin tx-sender) err-not-authorized)
    (asserts! (get is-active student) err-not-authorized)
    (asserts! (not already-marked) err-already-marked)
    
    (map-set daily-attendance-check
      { student-id: student-id, date: current-date }
      { marked: true }
    )
    
    (map-set attendance-log
      { student-id: student-id, record-id: record-id }
      {
        attendance-date: current-date,
        reward-amount: reward-amount,
        streak-at-time: new-streak,
        day: current-date
      }
    )
    
    (map-set students
      { student-id: student-id }
      (merge student {
        total-attendance: (+ (get total-attendance student) u1),
        current-streak: new-streak,
        token-balance: (+ (get token-balance student) reward-amount),
        total-earned: (+ (get total-earned student) reward-amount),
        last-attendance-day: current-date
      })
    )
    
    (var-set total-tokens-distributed (+ (var-get total-tokens-distributed) reward-amount))
    (var-set attendance-records-count (+ (var-get attendance-records-count) u1))
    (ok reward-amount)
  )
)

;; Redeem tokens for rewards
(define-public (redeem-tokens (student-id uint) (amount uint) (description (string-ascii 200)))
  (let
    (
      (student (unwrap! (map-get? students { student-id: student-id }) err-student-not-found))
      (current-balance (get token-balance student))
      (redemption-id (increment-redemption-count student-id))
      (min-amount (var-get min-redemption-amount))
      (max-amount (var-get max-redemption-amount))
      (today (var-get current-day))
    )
    (asserts! (not (var-get system-paused)) err-system-paused)
    (asserts! (get is-active student) err-not-authorized)
    (asserts! (>= amount min-amount) err-invalid-amount)
    (asserts! (<= amount max-amount) err-redemption-limit)
    (asserts! (>= current-balance amount) err-insufficient-balance)
    
    (map-set redemption-history
      { student-id: student-id, redemption-id: redemption-id }
      {
        amount: amount,
        description: description,
        redeemed-at: today,
        day: today
      }
    )
    
    (map-set students
      { student-id: student-id }
      (merge student {
        token-balance: (- current-balance amount),
        total-redeemed: (+ (get total-redeemed student) amount)
      })
    )
    
    (var-set total-tokens-redeemed (+ (var-get total-tokens-redeemed) amount))
    (ok true)
  )
)

;; Transfer tokens between students
(define-public (transfer-tokens (from-student uint) (to-student uint) (amount uint))
  (let
    (
      (from-student-data (unwrap! (map-get? students { student-id: from-student }) err-student-not-found))
      (to-student-data (unwrap! (map-get? students { student-id: to-student }) err-student-not-found))
      (from-balance (get token-balance from-student-data))
    )
    (asserts! (not (var-get system-paused)) err-system-paused)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= from-balance amount) err-insufficient-balance)
    (asserts! (get is-active from-student-data) err-not-authorized)
    (asserts! (get is-active to-student-data) err-not-authorized)
    
    (map-set students
      { student-id: from-student }
      (merge from-student-data {
        token-balance: (- from-balance amount)
      })
    )
    
    (map-set students
      { student-id: to-student }
      (merge to-student-data {
        token-balance: (+ (get token-balance to-student-data) amount)
      })
    )
    
    (ok true)
  )
)

;; Award bonus tokens for perfect attendance
(define-public (award-perfect-attendance-bonus (student-id uint) (attendance-count uint))
  (let
    (
      (student (unwrap! (map-get? students { student-id: student-id }) err-student-not-found))
      (bonus (var-get perfect-attendance-bonus))
    )
    (asserts! (is-admin tx-sender) err-not-authorized)
    (asserts! (not (var-get system-paused)) err-system-paused)
    (asserts! (>= attendance-count u30) err-invalid-amount)
    (asserts! (get is-active student) err-not-authorized)
    
    (map-set students
      { student-id: student-id }
      (merge student {
        token-balance: (+ (get token-balance student) bonus),
        total-earned: (+ (get total-earned student) bonus)
      })
    )
    
    (var-set total-tokens-distributed (+ (var-get total-tokens-distributed) bonus))
    (ok bonus)
  )
)

;; Update student status
(define-public (update-student-status (student-id uint) (active bool))
  (let
    (
      (student (unwrap! (map-get? students { student-id: student-id }) err-student-not-found))
    )
    (asserts! (is-admin tx-sender) err-not-authorized)
    
    (map-set students
      { student-id: student-id }
      (merge student { is-active: active })
    )
    
    (ok true)
  )
)

;; Admin Functions

(define-public (add-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set admins
      { admin: new-admin }
      { authorized: true }
    )
    
    (ok true)
  )
)

(define-public (remove-admin (admin-to-remove principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set admins
      { admin: admin-to-remove }
      { authorized: false }
    )
    
    (ok true)
  )
)

(define-public (update-base-reward (new-reward uint))
  (begin
    (asserts! (is-admin tx-sender) err-not-authorized)
    (asserts! (> new-reward u0) err-invalid-amount)
    
    (var-set base-attendance-reward new-reward)
    (ok true)
  )
)

(define-public (update-streak-bonus-rate (new-rate uint))
  (begin
    (asserts! (is-admin tx-sender) err-not-authorized)
    (asserts! (> new-rate u0) err-invalid-amount)
    
    (var-set streak-bonus-rate new-rate)
    (ok true)
  )
)

(define-public (update-perfect-bonus (new-bonus uint))
  (begin
    (asserts! (is-admin tx-sender) err-not-authorized)
    (asserts! (> new-bonus u0) err-invalid-amount)
    
    (var-set perfect-attendance-bonus new-bonus)
    (ok true)
  )
)

(define-public (update-redemption-limits (min-amount uint) (max-amount uint))
  (begin
    (asserts! (is-admin tx-sender) err-not-authorized)
    (asserts! (> min-amount u0) err-invalid-amount)
    (asserts! (> max-amount min-amount) err-invalid-amount)
    
    (var-set min-redemption-amount min-amount)
    (var-set max-redemption-amount max-amount)
    (ok true)
  )
)

(define-public (set-system-status (paused bool))
  (begin
    (asserts! (is-admin tx-sender) err-not-authorized)
    
    (var-set system-paused paused)
    (ok true)
  )
)

(define-public (reset-student-streak (student-id uint))
  (let
    (
      (student (unwrap! (map-get? students { student-id: student-id }) err-student-not-found))
    )
    (asserts! (is-admin tx-sender) err-not-authorized)
    
    (map-set students
      { student-id: student-id }
      (merge student { current-streak: u0 })
    )
    
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-student-info (student-id uint))
  (map-get? students { student-id: student-id })
)

(define-read-only (get-token-balance (student-id uint))
  (match (map-get? students { student-id: student-id })
    student (ok (get token-balance student))
    err-student-not-found
  )
)

(define-read-only (get-attendance-record (student-id uint) (record-id uint))
  (map-get? attendance-log { student-id: student-id, record-id: record-id })
)

(define-read-only (get-redemption-record (student-id uint) (redemption-id uint))
  (map-get? redemption-history { student-id: student-id, redemption-id: redemption-id })
)

(define-read-only (get-student-attendance-count (student-id uint))
  (default-to u0 (get count (map-get? student-attendance-count { student-id: student-id })))
)

(define-read-only (get-student-redemption-count (student-id uint))
  (default-to u0 (get count (map-get? student-redemption-count { student-id: student-id })))
)

(define-read-only (get-streak-count (student-id uint))
  (match (map-get? students { student-id: student-id })
    student (ok (get current-streak student))
    err-student-not-found
  )
)

(define-read-only (check-attendance-today (student-id uint))
  (let
    (
      (current-date (get-current-date))
    )
    (default-to false (get marked (map-get? daily-attendance-check { student-id: student-id, date: current-date })))
  )
)

(define-read-only (calculate-potential-reward (student-id uint))
  (match (map-get? students { student-id: student-id })
    student (ok (calculate-attendance-reward (+ (get current-streak student) u1)))
    err-student-not-found
  )
)

(define-read-only (get-system-status)
  (var-get system-paused)
)

(define-read-only (get-base-reward)
  (var-get base-attendance-reward)
)

(define-read-only (get-streak-bonus-rate)
  (var-get streak-bonus-rate)
)

(define-read-only (get-perfect-attendance-bonus)
  (var-get perfect-attendance-bonus)
)

(define-read-only (get-redemption-limits)
  {
    min: (var-get min-redemption-amount),
    max: (var-get max-redemption-amount)
  }
)

(define-read-only (get-total-students)
  (var-get total-students)
)

(define-read-only (get-total-tokens-distributed)
  (var-get total-tokens-distributed)
)

(define-read-only (get-total-tokens-redeemed)
  (var-get total-tokens-redeemed)
)

(define-read-only (get-attendance-records-count)
  (var-get attendance-records-count)
)

(define-read-only (is-authorized-admin (admin principal))
  (is-admin admin)
)

(define-read-only (get-contract-owner)
  contract-owner
)

(define-read-only (get-student-statistics (student-id uint))
  (match (map-get? students { student-id: student-id })
    student (ok {
      total-attendance: (get total-attendance student),
      current-streak: (get current-streak student),
      token-balance: (get token-balance student),
      total-earned: (get total-earned student),
      total-redeemed: (get total-redeemed student),
      attendance-count: (get-student-attendance-count student-id),
      redemption-count: (get-student-redemption-count student-id)
    })
    err-student-not-found
  )
)

(define-read-only (get-system-statistics)
  {
    total-students: (var-get total-students),
    total-tokens-distributed: (var-get total-tokens-distributed),
    total-tokens-redeemed: (var-get total-tokens-redeemed),
    attendance-records-count: (var-get attendance-records-count),
    system-paused: (var-get system-paused)
  }
)

;; title: attendance-rewards
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

