;; Virtual Event Management Platform
;; A decentralized platform for organizing and attending virtual events with integrated ticketing,
;; automated refund processing, access control, event ratings, and organizer reputation tracking

;; Error constants
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-UNAUTHORIZED-ACCESS (err u102))
(define-constant ERR-EVENT-NOT-ACTIVE (err u103))
(define-constant ERR-EVENT-FULL (err u104))
(define-constant ERR-INSUFFICIENT-PAYMENT (err u105))
(define-constant ERR-ALREADY-REGISTERED (err u106))
(define-constant ERR-REFUND-NOT-ALLOWED (err u107))
(define-constant ERR-EVENT-STARTED (err u108))
(define-constant ERR-INVALID-TIME (err u109))
(define-constant ERR-INVALID-CAPACITY (err u110))
(define-constant ERR-INVALID-RATING (err u111))
(define-constant ERR-EVENT-NOT-COMPLETED (err u112))
(define-constant ERR-ALREADY-RATED (err u113))
(define-constant ERR-INVALID-FEE-PERCENTAGE (err u114))
(define-constant ERR-INVALID-INPUT (err u115))
(define-constant ERR-INVALID-AMOUNT (err u116))
(define-constant ERR-EMPTY-STRING (err u117))

;; Contract configuration
(define-constant contract-owner-address tx-sender)
(define-constant max-price-limit u1000000000)
(define-constant max-fee-percentage u1000)
(define-constant min-rating-value u1)
(define-constant max-rating-value u5)
(define-constant fee-basis-points-divisor u10000)

;; Event lifecycle status values
(define-constant event-status-active u1)
(define-constant event-status-cancelled u2)
(define-constant event-status-completed u3)

;; Ticket type identifier
(define-constant ticket-type-standard "standard")

;; Platform state variables
(define-data-var next-available-event-id uint u1)
(define-data-var platform-commission-basis-points uint u250)

;; Event data structure
(define-map event-registry
    { event-id: uint }
    {
        organizer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        start-time: uint,
        end-time: uint,
        ticket-price: uint,
        max-capacity: uint,
        current-attendees: uint,
        status: uint,
        refund-deadline: uint,
        meeting-link: (string-ascii 200),
        created-at: uint
    }
)

;; Ticket ownership and status tracking
(define-map ticket-registry
    { event-id: uint, attendee: principal }
    {
        purchased-at: uint,
        access-granted: bool,
        refunded: bool,
        ticket-type: (string-ascii 20)
    }
)

;; Organizer performance metrics
(define-map organizer-profile
    { organizer: principal }
    {
        events-created: uint,
        total-revenue: uint,
        rating: uint,
        total-ratings: uint
    }
)

;; Event feedback and reviews
(define-map event-feedback
    { event-id: uint, attendee: principal }
    {
        rating: uint,
        review: (string-ascii 200),
        created-at: uint
    }
)

;; String validation functions
(define-private (validate-title-string (input-string (string-ascii 100)))
    (> (len input-string) u0)
)

(define-private (validate-description-string (input-string (string-ascii 500)))
    (> (len input-string) u0)
)

(define-private (validate-link-string (input-string (string-ascii 200)))
    (> (len input-string) u0)
)

(define-private (validate-review-string (input-string (string-ascii 200)))
    (> (len input-string) u0)
)

;; Numeric validation functions
(define-private (validate-price-range (price-amount uint))
    (and (>= price-amount u0) (<= price-amount max-price-limit))
)

(define-private (validate-withdrawal-amount (withdrawal-amount uint))
    (and (> withdrawal-amount u0) (<= withdrawal-amount max-price-limit))
)

;; Read-only accessor functions
(define-read-only (get-event-details (event-id uint))
    (map-get? event-registry { event-id: event-id })
)

(define-read-only (get-ticket-info (event-id uint) (attendee-address principal))
    (map-get? ticket-registry { event-id: event-id, attendee: attendee-address })
)

(define-read-only (get-organizer-profile (organizer-address principal))
    (default-to 
        { events-created: u0, total-revenue: u0, rating: u0, total-ratings: u0 }
        (map-get? organizer-profile { organizer: organizer-address })
    )
)

(define-read-only (get-event-feedback-details (event-id uint) (attendee-address principal))
    (map-get? event-feedback { event-id: event-id, attendee: attendee-address })
)

(define-read-only (check-event-active-status (event-id uint))
    (match (get-event-details event-id)
        event-details (is-eq (get status event-details) event-status-active)
        false
    )
)

(define-read-only (verify-ticket-ownership (event-id uint) (attendee-address principal))
    (match (get-ticket-info event-id attendee-address)
        ticket-details (and 
            (not (get refunded ticket-details))
            (get access-granted ticket-details)
        )
        false
    )
)

(define-read-only (check-refund-eligibility (event-id uint) (attendee-address principal))
    (match (get-event-details event-id)
        event-details 
        (match (get-ticket-info event-id attendee-address)
            ticket-details (and
                (not (get refunded ticket-details))
                (<= stacks-block-height (get refund-deadline event-details))
                (< stacks-block-height (get start-time event-details))
            )
            false
        )
        false
    )
)

(define-read-only (get-current-platform-fee)
    (var-get platform-commission-basis-points)
)

(define-read-only (compute-platform-commission (ticket-amount uint))
    (/ (* ticket-amount (var-get platform-commission-basis-points)) fee-basis-points-divisor)
)

(define-read-only (get-remaining-capacity (event-id uint))
    (match (get-event-details event-id)
        event-details (- (get max-capacity event-details) (get current-attendees event-details))
        u0
    )
)

;; Private helper for updating organizer statistics
(define-private (modify-organizer-metrics (organizer-address principal) (event-count-increment uint) (revenue-adjustment uint))
    (let 
        (
            (existing-profile (get-organizer-profile organizer-address))
        )
        (map-set organizer-profile 
            { organizer: organizer-address }
            {
                events-created: (+ (get events-created existing-profile) event-count-increment),
                total-revenue: (+ (get total-revenue existing-profile) revenue-adjustment),
                rating: (get rating existing-profile),
                total-ratings: (get total-ratings existing-profile)
            }
        )
    )
)

;; Private helper for calculating and updating organizer rating
(define-private (recalculate-organizer-rating (organizer-address principal) (new-rating-value uint))
    (let 
        (
            (existing-profile (get-organizer-profile organizer-address))
            (current-avg-rating (get rating existing-profile))
            (current-rating-count (get total-ratings existing-profile))
            (incremented-rating-count (+ current-rating-count u1))
            (recalculated-avg-rating (/ (+ (* current-avg-rating current-rating-count) new-rating-value) incremented-rating-count))
        )
        (map-set organizer-profile 
            { organizer: organizer-address }
            (merge existing-profile {
                rating: recalculated-avg-rating,
                total-ratings: incremented-rating-count
            })
        )
    )
)

;; Public function to create a new virtual event
(define-public (create-virtual-event 
    (event-title (string-ascii 100))
    (event-description (string-ascii 500))
    (scheduled-start-time uint)
    (scheduled-end-time uint)
    (ticket-cost uint)
    (maximum-attendee-capacity uint)
    (refund-cutoff-time uint)
    (virtual-meeting-url (string-ascii 200))
)
    (let 
        (
            (assigned-event-id (var-get next-available-event-id))
            (current-block-height stacks-block-height)
        )
        (asserts! (validate-title-string event-title) ERR-EMPTY-STRING)
        (asserts! (validate-description-string event-description) ERR-EMPTY-STRING)
        (asserts! (validate-price-range ticket-cost) ERR-INVALID-INPUT)
        (asserts! (validate-link-string virtual-meeting-url) ERR-EMPTY-STRING)
        (asserts! (> scheduled-start-time current-block-height) ERR-INVALID-TIME)
        (asserts! (> scheduled-end-time scheduled-start-time) ERR-INVALID-TIME)
        (asserts! (> maximum-attendee-capacity u0) ERR-INVALID-CAPACITY)
        (asserts! (<= refund-cutoff-time scheduled-start-time) ERR-INVALID-TIME)
        
        (map-set event-registry 
            { event-id: assigned-event-id }
            {
                organizer: tx-sender,
                title: event-title,
                description: event-description,
                start-time: scheduled-start-time,
                end-time: scheduled-end-time,
                ticket-price: ticket-cost,
                max-capacity: maximum-attendee-capacity,
                current-attendees: u0,
                status: event-status-active,
                refund-deadline: refund-cutoff-time,
                meeting-link: virtual-meeting-url,
                created-at: current-block-height
            }
        )
        
        (modify-organizer-metrics tx-sender u1 u0)
        (var-set next-available-event-id (+ assigned-event-id u1))
        
        (ok assigned-event-id)
    )
)

;; Public function to purchase event ticket
(define-public (purchase-event-ticket (event-id uint))
    (let 
        (
            (event-details (unwrap! (get-event-details event-id) ERR-NOT-FOUND))
            (base-ticket-cost (get ticket-price event-details))
            (calculated-platform-fee (compute-platform-commission base-ticket-cost))
            (total-payment-required (+ base-ticket-cost calculated-platform-fee))
        )
        (asserts! (is-eq (get status event-details) event-status-active) ERR-EVENT-NOT-ACTIVE)
        (asserts! (< (get current-attendees event-details) (get max-capacity event-details)) ERR-EVENT-FULL)
        (asserts! (is-none (get-ticket-info event-id tx-sender)) ERR-ALREADY-REGISTERED)
        (asserts! (< stacks-block-height (get start-time event-details)) ERR-EVENT-STARTED)
        
        (try! (stx-transfer? base-ticket-cost tx-sender (get organizer event-details)))
        
        (if (> calculated-platform-fee u0)
            (try! (stx-transfer? calculated-platform-fee tx-sender contract-owner-address))
            true
        )
        
        (map-set ticket-registry 
            { event-id: event-id, attendee: tx-sender }
            {
                purchased-at: stacks-block-height,
                access-granted: true,
                refunded: false,
                ticket-type: ticket-type-standard
            }
        )
        
        (map-set event-registry 
            { event-id: event-id }
            (merge event-details { current-attendees: (+ (get current-attendees event-details) u1) })
        )
        
        (modify-organizer-metrics (get organizer event-details) u0 base-ticket-cost)
        
        (ok true)
    )
)

;; Public function to request ticket refund
(define-public (request-ticket-refund (event-id uint))
    (let 
        (
            (event-details (unwrap! (get-event-details event-id) ERR-NOT-FOUND))
            (ticket-details (unwrap! (get-ticket-info event-id tx-sender) ERR-NOT-FOUND))
            (refund-payment-amount (get ticket-price event-details))
        )
        (asserts! (not (get refunded ticket-details)) ERR-REFUND-NOT-ALLOWED)
        (asserts! (<= stacks-block-height (get refund-deadline event-details)) ERR-REFUND-NOT-ALLOWED)
        (asserts! (< stacks-block-height (get start-time event-details)) ERR-EVENT-STARTED)
        
        (try! (stx-transfer? refund-payment-amount (get organizer event-details) tx-sender))
        
        (map-set ticket-registry 
            { event-id: event-id, attendee: tx-sender }
            (merge ticket-details { refunded: true, access-granted: false })
        )
        
        (map-set event-registry 
            { event-id: event-id }
            (merge event-details { current-attendees: (- (get current-attendees event-details) u1) })
        )
        
        (modify-organizer-metrics (get organizer event-details) u0 (- u0 refund-payment-amount))
        
        (ok true)
    )
)

;; Public function to cancel an event
(define-public (cancel-scheduled-event (event-id uint))
    (let 
        (
            (event-details (unwrap! (get-event-details event-id) ERR-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender (get organizer event-details)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-eq (get status event-details) event-status-active) ERR-EVENT-NOT-ACTIVE)
        (asserts! (< stacks-block-height (get start-time event-details)) ERR-EVENT-STARTED)
        
        (map-set event-registry 
            { event-id: event-id }
            (merge event-details { status: event-status-cancelled })
        )
        
        (ok true)
    )
)

;; Public function to mark event as completed
(define-public (mark-event-completed (event-id uint))
    (let 
        (
            (event-details (unwrap! (get-event-details event-id) ERR-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender (get organizer event-details)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-eq (get status event-details) event-status-active) ERR-EVENT-NOT-ACTIVE)
        (asserts! (>= stacks-block-height (get end-time event-details)) ERR-INVALID-TIME)
        
        (map-set event-registry 
            { event-id: event-id }
            (merge event-details { status: event-status-completed })
        )
        
        (ok true)
    )
)

;; Public function to submit event rating and review
(define-public (submit-event-rating (event-id uint) (rating-score uint) (review-text (string-ascii 200)))
    (let 
        (
            (event-details (unwrap! (get-event-details event-id) ERR-NOT-FOUND))
            (ticket-details (unwrap! (get-ticket-info event-id tx-sender) ERR-UNAUTHORIZED-ACCESS))
        )
        (asserts! (validate-review-string review-text) ERR-EMPTY-STRING)
        (asserts! (and (>= rating-score min-rating-value) (<= rating-score max-rating-value)) ERR-INVALID-RATING)
        (asserts! (is-eq (get status event-details) event-status-completed) ERR-EVENT-NOT-COMPLETED)
        (asserts! (verify-ticket-ownership event-id tx-sender) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-none (get-event-feedback-details event-id tx-sender)) ERR-ALREADY-RATED)
        
        (map-set event-feedback 
            { event-id: event-id, attendee: tx-sender }
            {
                rating: rating-score,
                review: review-text,
                created-at: stacks-block-height
            }
        )
        
        (recalculate-organizer-rating (get organizer event-details) rating-score)
        
        (ok true)
    )
)

;; Public function to update virtual meeting link
(define-public (update-virtual-meeting-link (event-id uint) (updated-meeting-url (string-ascii 200)))
    (let 
        (
            (event-details (unwrap! (get-event-details event-id) ERR-NOT-FOUND))
        )
        (asserts! (validate-link-string updated-meeting-url) ERR-EMPTY-STRING)
        (asserts! (is-eq tx-sender (get organizer event-details)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-eq (get status event-details) event-status-active) ERR-EVENT-NOT-ACTIVE)
        
        (map-set event-registry 
            { event-id: event-id }
            (merge event-details { meeting-link: updated-meeting-url })
        )
        
        (ok true)
    )
)

;; Admin function to adjust platform commission rate
(define-public (adjust-platform-commission (new-commission-basis-points uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner-address) ERR-OWNER-ONLY)
        (asserts! (<= new-commission-basis-points max-fee-percentage) ERR-INVALID-FEE-PERCENTAGE)
        (var-set platform-commission-basis-points new-commission-basis-points)
        (ok true)
    )
)

;; Admin function for emergency fund withdrawal
(define-public (execute-emergency-withdrawal (withdrawal-amount uint))
    (begin
        (asserts! (validate-withdrawal-amount withdrawal-amount) ERR-INVALID-AMOUNT)
        (asserts! (is-eq tx-sender contract-owner-address) ERR-OWNER-ONLY)
        (try! (stx-transfer? withdrawal-amount (as-contract tx-sender) contract-owner-address))
        (ok true)
    )
)