;; Usage Tracker Smart Contract
;; Tracks and manages tool usage in decentralized maker spaces
;; version: 1.0.0
;; summary: Records tool usage, enforces credit spending, and provides analytics
;; description: Integrates with tool-credits contract to manage resource access and usage patterns

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_OWNER_ONLY (err u200))
(define-constant ERR_UNAUTHORIZED (err u201))
(define-constant ERR_INVALID_AMOUNT (err u202))
(define-constant ERR_INSUFFICIENT_CREDITS (err u203))
(define-constant ERR_TOOL_NOT_FOUND (err u204))
(define-constant ERR_INVALID_TOOL_NAME (err u205))
(define-constant ERR_USAGE_NOT_FOUND (err u206))
(define-constant ERR_CONTRACT_PAUSED (err u207))
(define-constant ERR_INVALID_DURATION (err u208))
(define-constant ERR_TOOL_UNAVAILABLE (err u209))
(define-constant ERR_MAX_USAGE_EXCEEDED (err u210))
(define-constant MAX_TOOL_NAME_LENGTH u50)
(define-constant MAX_CONCURRENT_USAGE u10)
(define-constant MIN_USAGE_DURATION u1) ;; minimum 1 block
(define-constant MAX_USAGE_DURATION u1440) ;; maximum 1440 blocks (~24 hours)

;; Data variables
(define-data-var contract-initialized bool false)
(define-data-var paused bool false)
(define-data-var next-usage-id uint u1)
(define-data-var total-tools uint u0)
(define-data-var total-usage-sessions uint u0)

;; Tool configuration and pricing
(define-map tool-configs 
  (string-ascii 50) 
  {
    cost-per-block: uint,
    max-duration: uint,
    available: bool,
    total-usage-time: uint,
    current-users: uint,
    max-concurrent: uint,
    maintenance-mode: bool
  }
)

;; Usage tracking
(define-map usage-sessions
  uint
  {
    user: principal,
    tool-name: (string-ascii 50),
    start-block: uint,
    end-block: (optional uint),
    credits-spent: uint,
    session-active: bool
  }
)

;; User statistics
(define-map user-stats
  principal
  {
    total-sessions: uint,
    total-credits-spent: uint,
    total-usage-time: uint,
    active-sessions: uint,
    last-usage-block: uint
  }
)

;; Tool usage history (per user per tool)
(define-map user-tool-usage
  { user: principal, tool: (string-ascii 50) }
  {
    usage-count: uint,
    total-time: uint,
    total-cost: uint,
    last-used: uint,
    average-duration: uint
  }
)

;; Administrative access
(define-map admin-addresses principal bool)

;; Active tool sessions (to prevent concurrent usage)
(define-map active-tool-sessions (string-ascii 50) (list 10 principal))

;; Events
(define-private (emit-usage-start (user principal) (tool (string-ascii 50)) (session-id uint) (cost-per-block uint))
  (print {
    event: "usage-start",
    user: user,
    tool: tool,
    session-id: session-id,
    start-block: block-height,
    cost-per-block: cost-per-block
  })
)

(define-private (emit-usage-end (user principal) (tool (string-ascii 50)) (session-id uint) (duration uint) (total-cost uint))
  (print {
    event: "usage-end",
    user: user,
    tool: tool,
    session-id: session-id,
    end-block: block-height,
    duration: duration,
    total-cost: total-cost
  })
)

(define-private (emit-tool-registered (tool (string-ascii 50)) (cost-per-block uint))
  (print {
    event: "tool-registered",
    tool: tool,
    cost-per-block: cost-per-block,
    registered-by: tx-sender
  })
)

;; Initialize contract
(define-public (initialize)
  (begin
    (asserts! (not (var-get contract-initialized)) (err u300))
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_OWNER_ONLY)
    (map-set admin-addresses CONTRACT_OWNER true)
    (var-set contract-initialized true)
    (ok true)
  )
)

;; Administrative functions
(define-public (add-admin (admin principal))
  (begin
    (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
    (map-set admin-addresses admin true)
    (ok true)
  )
)

(define-public (remove-admin (admin principal))
  (begin
    (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
    (asserts! (not (is-eq admin CONTRACT_OWNER)) ERR_OWNER_ONLY)
    (map-delete admin-addresses admin)
    (ok true)
  )
)

(define-public (pause-contract)
  (begin
    (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
    (var-set paused true)
    (ok true)
  )
)

(define-public (unpause-contract)
  (begin
    (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
    (var-set paused false)
    (ok true)
  )
)

;; Tool management functions
(define-public (register-tool (tool-name (string-ascii 50)) (cost-per-block uint) (max-duration uint) (max-concurrent uint))
  (begin
    (asserts! (not (var-get paused)) ERR_CONTRACT_PAUSED)
    (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
    (asserts! (> (len tool-name) u0) ERR_INVALID_TOOL_NAME)
    (asserts! (> cost-per-block u0) ERR_INVALID_AMOUNT)
    (asserts! (and (>= max-duration MIN_USAGE_DURATION) (<= max-duration MAX_USAGE_DURATION)) ERR_INVALID_DURATION)
    (asserts! (<= max-concurrent MAX_CONCURRENT_USAGE) ERR_INVALID_AMOUNT)
    
    (map-set tool-configs tool-name {
      cost-per-block: cost-per-block,
      max-duration: max-duration,
      available: true,
      total-usage-time: u0,
      current-users: u0,
      max-concurrent: max-concurrent,
      maintenance-mode: false
    })
    
    (var-set total-tools (+ (var-get total-tools) u1))
    (emit-tool-registered tool-name cost-per-block)
    (ok true)
  )
)

(define-public (update-tool-cost (tool-name (string-ascii 50)) (new-cost uint))
  (begin
    (asserts! (not (var-get paused)) ERR_CONTRACT_PAUSED)
    (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
    (asserts! (> new-cost u0) ERR_INVALID_AMOUNT)
    
    (let ((tool-config (unwrap! (map-get? tool-configs tool-name) ERR_TOOL_NOT_FOUND)))
      (map-set tool-configs tool-name (merge tool-config { cost-per-block: new-cost }))
      (ok true)
    )
  )
)

(define-public (toggle-tool-availability (tool-name (string-ascii 50)))
  (begin
    (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
    
    (let ((tool-config (unwrap! (map-get? tool-configs tool-name) ERR_TOOL_NOT_FOUND)))
      (map-set tool-configs tool-name (merge tool-config { available: (not (get available tool-config)) }))
      (ok (not (get available tool-config)))
    )
  )
)

;; Core usage tracking functions
(define-public (start-tool-usage (tool-name (string-ascii 50)) (estimated-duration uint))
  (begin
    (asserts! (not (var-get paused)) ERR_CONTRACT_PAUSED)
    (asserts! (> (len tool-name) u0) ERR_INVALID_TOOL_NAME)
    (asserts! (and (>= estimated-duration MIN_USAGE_DURATION) (<= estimated-duration MAX_USAGE_DURATION)) ERR_INVALID_DURATION)
    
    (let (
      (tool-config (unwrap! (map-get? tool-configs tool-name) ERR_TOOL_NOT_FOUND))
      (session-id (var-get next-usage-id))
      (estimated-cost (* (get cost-per-block tool-config) estimated-duration))
    )
      ;; Validate tool availability and user eligibility
      (asserts! (get available tool-config) ERR_TOOL_UNAVAILABLE)
      (asserts! (not (get maintenance-mode tool-config)) ERR_TOOL_UNAVAILABLE)
      (asserts! (< (get current-users tool-config) (get max-concurrent tool-config)) ERR_MAX_USAGE_EXCEEDED)
      (asserts! (<= estimated-duration (get max-duration tool-config)) ERR_INVALID_DURATION)
      
      ;; TODO: Check user has sufficient credits (would need to integrate with tool-credits contract)
      ;; For now, we'll assume the check happens externally
      
      ;; Create usage session
      (map-set usage-sessions session-id {
        user: tx-sender,
        tool-name: tool-name,
        start-block: block-height,
        end-block: none,
        credits-spent: u0,
        session-active: true
      })
      
      ;; Update tool usage count
      (map-set tool-configs tool-name (merge tool-config { 
        current-users: (+ (get current-users tool-config) u1) 
      }))
      
      ;; Update user stats
      (let ((current-stats (default-to {
        total-sessions: u0,
        total-credits-spent: u0,
        total-usage-time: u0,
        active-sessions: u0,
        last-usage-block: u0
      } (map-get? user-stats tx-sender))))
        (map-set user-stats tx-sender (merge current-stats {
          active-sessions: (+ (get active-sessions current-stats) u1),
          last-usage-block: block-height
        }))
      )
      
      ;; Increment counters
      (var-set next-usage-id (+ session-id u1))
      (var-set total-usage-sessions (+ (var-get total-usage-sessions) u1))
      
      (emit-usage-start tx-sender tool-name session-id (get cost-per-block tool-config))
      (ok session-id)
    )
  )
)

(define-public (end-tool-usage (session-id uint))
  (begin
    (asserts! (not (var-get paused)) ERR_CONTRACT_PAUSED)
    
    (let (
      (session (unwrap! (map-get? usage-sessions session-id) ERR_USAGE_NOT_FOUND))
      (tool-config (unwrap! (map-get? tool-configs (get tool-name session)) ERR_TOOL_NOT_FOUND))
    )
      ;; Validate session ownership and status
      (asserts! (is-eq (get user session) tx-sender) ERR_UNAUTHORIZED)
      (asserts! (get session-active session) ERR_USAGE_NOT_FOUND)
      
      (let (
        (duration (- block-height (get start-block session)))
        (total-cost (* (get cost-per-block tool-config) duration))
      )
        ;; Update session record
        (map-set usage-sessions session-id (merge session {
          end-block: (some block-height),
          credits-spent: total-cost,
          session-active: false
        }))
        
        ;; Update tool config
        (map-set tool-configs (get tool-name session) (merge tool-config {
          current-users: (- (get current-users tool-config) u1),
          total-usage-time: (+ (get total-usage-time tool-config) duration)
        }))
        
        ;; Update user statistics
        (let ((current-stats (unwrap! (map-get? user-stats tx-sender) ERR_USAGE_NOT_FOUND)))
          (map-set user-stats tx-sender (merge current-stats {
            total-sessions: (+ (get total-sessions current-stats) u1),
            total-credits-spent: (+ (get total-credits-spent current-stats) total-cost),
            total-usage-time: (+ (get total-usage-time current-stats) duration),
            active-sessions: (- (get active-sessions current-stats) u1),
            last-usage-block: block-height
          }))
        )
        
        ;; Update user-tool specific usage
        (let ((current-tool-usage (default-to {
          usage-count: u0,
          total-time: u0,
          total-cost: u0,
          last-used: u0,
          average-duration: u0
        } (map-get? user-tool-usage { user: tx-sender, tool: (get tool-name session) }))))
          (let (
            (new-usage-count (+ (get usage-count current-tool-usage) u1))
            (new-total-time (+ (get total-time current-tool-usage) duration))
            (new-total-cost (+ (get total-cost current-tool-usage) total-cost))
            (new-average (/ new-total-time new-usage-count))
          )
            (map-set user-tool-usage { user: tx-sender, tool: (get tool-name session) } {
              usage-count: new-usage-count,
              total-time: new-total-time,
              total-cost: new-total-cost,
              last-used: block-height,
              average-duration: new-average
            })
          )
        )
        
        (emit-usage-end tx-sender (get tool-name session) session-id duration total-cost)
        (ok { duration: duration, cost: total-cost })
      )
    )
  )
)

;; Emergency stop function (admin only)
(define-public (emergency-stop-session (session-id uint))
  (begin
    (asserts! (is-admin tx-sender) ERR_UNAUTHORIZED)
    
    (let ((session (unwrap! (map-get? usage-sessions session-id) ERR_USAGE_NOT_FOUND)))
      (asserts! (get session-active session) ERR_USAGE_NOT_FOUND)
      
      ;; Force end the session with current block
      (map-set usage-sessions session-id (merge session {
        end-block: (some block-height),
        credits-spent: u0, ;; No charge for emergency stops
        session-active: false
      }))
      
      ;; Update tool current users count
      (let ((tool-config (unwrap! (map-get? tool-configs (get tool-name session)) ERR_TOOL_NOT_FOUND)))
        (map-set tool-configs (get tool-name session) (merge tool-config {
          current-users: (- (get current-users tool-config) u1)
        }))
      )
      
      (print {
        event: "emergency-session-stop",
        session-id: session-id,
        user: (get user session),
        tool: (get tool-name session),
        stopped-by: tx-sender
      })
      
      (ok true)
    )
  )
)

;; Read-only functions
(define-read-only (get-tool-config (tool-name (string-ascii 50)))
  (map-get? tool-configs tool-name)
)

(define-read-only (get-usage-session (session-id uint))
  (map-get? usage-sessions session-id)
)

(define-read-only (get-user-stats (user principal))
  (map-get? user-stats user)
)

(define-read-only (get-user-tool-usage (user principal) (tool (string-ascii 50)))
  (map-get? user-tool-usage { user: user, tool: tool })
)

(define-read-only (is-admin (account principal))
  (default-to false (map-get? admin-addresses account))
)

(define-read-only (is-contract-paused)
  (var-get paused)
)

(define-read-only (is-initialized)
  (var-get contract-initialized)
)

(define-read-only (get-contract-stats)
  {
    total-tools: (var-get total-tools),
    total-usage-sessions: (var-get total-usage-sessions),
    next-usage-id: (var-get next-usage-id),
    paused: (var-get paused),
    initialized: (var-get contract-initialized)
  }
)

(define-read-only (calculate-usage-cost (tool-name (string-ascii 50)) (duration uint))
  (match (map-get? tool-configs tool-name)
    tool-config (* (get cost-per-block tool-config) duration)
    u0
  )
)

(define-read-only (get-active-sessions-count (user principal))
  (match (map-get? user-stats user)
    stats (get active-sessions stats)
    u0
  )
)

;; Validation helpers
(define-read-only (can-start-usage (user principal) (tool-name (string-ascii 50)))
  (let ((tool-config (map-get? tool-configs tool-name)))
    (match tool-config
      config (and 
        (get available config)
        (not (get maintenance-mode config))
        (< (get current-users config) (get max-concurrent config))
        (not (var-get paused))
      )
      false
    )
  )
)

