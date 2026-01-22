;; Event Manager Smart Contract
;; Manages conference setup, ticketing, speakers, and attendance

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-event-not-active (err u103))
(define-constant err-ticket-sold-out (err u104))
(define-constant err-already-registered (err u105))
(define-constant err-invalid-tier (err u106))

;; Data Variables
(define-data-var event-id-nonce uint u0)
(define-data-var session-id-nonce uint u0)
(define-data-var ticket-id-nonce uint u0)

;; Sponsor Tiers
(define-constant tier-bronze u1)
(define-constant tier-silver u2)
(define-constant tier-gold u3)
(define-constant tier-platinum u4)

;; Data Maps
(define-map events
  { event-id: uint }
  {
    organizer: principal,
    name: (string-utf8 200),
    description: (string-utf8 1000),
    start-date: uint,
    end-date: uint,
    max-attendees: uint,
    ticket-price: uint,
    tickets-sold: uint,
    is-active: bool,
    is-virtual: bool,
    venue: (string-utf8 200),
    created-at: uint
  }
)

(define-map sessions
  { session-id: uint }
  {
    event-id: uint,
    speaker: principal,
    title: (string-utf8 200),
    description: (string-utf8 500),
    start-time: uint,
    duration-minutes: uint,
    track: (string-ascii 50),
    capacity: uint,
    registered-count: uint,
    recording-url: (string-utf8 200)
  }
)

(define-map speakers
  { event-id: uint, speaker: principal }
  {
    name: (string-utf8 100),
    bio: (string-utf8 500),
    expertise: (string-utf8 200),
    is-verified: bool,
    total-sessions: uint,
    registered-at: uint
  }
)

(define-map tickets
  { ticket-id: uint }
  {
    event-id: uint,
    owner: principal,
    ticket-type: (string-ascii 20),
    purchased-at: uint,
    checked-in: bool,
    check-in-time: uint
  }
)

(define-map attendee-sessions
  { session-id: uint, attendee: principal }
  {
    registered: bool,
    attended: bool,
    feedback-rating: uint
  }
)

(define-map sponsors
  { event-id: uint, sponsor: principal }
  {
    name: (string-utf8 100),
    tier: uint,
    amount-paid: uint,
    logo-url: (string-utf8 200),
    website: (string-utf8 200),
    registered-at: uint
  }
)

(define-map event-revenue
  { event-id: uint }
  {
    total-ticket-sales: uint,
    total-sponsor-revenue: uint,
    withdrawn: uint,
    pending: uint
  }
)

;; Read-Only Functions

(define-read-only (get-event (event-id uint))
  (map-get? events { event-id: event-id })
)

(define-read-only (get-session (session-id uint))
  (map-get? sessions { session-id: session-id })
)

(define-read-only (get-speaker (event-id uint) (speaker principal))
  (map-get? speakers { event-id: event-id, speaker: speaker })
)

(define-read-only (get-ticket (ticket-id uint))
  (map-get? tickets { ticket-id: ticket-id })
)

(define-read-only (get-attendee-session (session-id uint) (attendee principal))
  (map-get? attendee-sessions { session-id: session-id, attendee: attendee })
)

(define-read-only (get-sponsor (event-id uint) (sponsor principal))
  (map-get? sponsors { event-id: event-id, sponsor: sponsor })
)

(define-read-only (get-event-revenue (event-id uint))
  (map-get? event-revenue { event-id: event-id })
)

;; Public Functions

;; Create event
(define-public (create-event (name (string-utf8 200)) (description (string-utf8 1000))
                            (start-date uint) (end-date uint) (max-attendees uint)
                            (ticket-price uint) (venue (string-utf8 200)) (is-virtual bool))
  (let
    (
      (new-event-id (+ (var-get event-id-nonce) u1))
    )
    (map-set events
      { event-id: new-event-id }
      {
        organizer: tx-sender,
        name: name,
        description: description,
        start-date: start-date,
        end-date: end-date,
        max-attendees: max-attendees,
        ticket-price: ticket-price,
        tickets-sold: u0,
        is-active: true,
        is-virtual: is-virtual,
        venue: venue,
        created-at: stacks-block-height
      }
    )
    (map-set event-revenue
      { event-id: new-event-id }
      {
        total-ticket-sales: u0,
        total-sponsor-revenue: u0,
        withdrawn: u0,
        pending: u0
      }
    )
    (var-set event-id-nonce new-event-id)
    (ok new-event-id)
  )
)

;; Register speaker
(define-public (register-speaker (event-id uint) (name (string-utf8 100)) 
                                 (bio (string-utf8 500)) (expertise (string-utf8 200)))
  (let
    (
      (event-data (unwrap! (map-get? events { event-id: event-id }) err-not-found))
    )
    (asserts! (get is-active event-data) err-event-not-active)
    (asserts! (is-none (map-get? speakers { event-id: event-id, speaker: tx-sender })) err-already-registered)
    
    (map-set speakers
      { event-id: event-id, speaker: tx-sender }
      {
        name: name,
        bio: bio,
        expertise: expertise,
        is-verified: false,
        total-sessions: u0,
        registered-at: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Create session
(define-public (create-session (event-id uint) (title (string-utf8 200)) 
                              (description (string-utf8 500)) (start-time uint)
                              (duration-minutes uint) (track (string-ascii 50)) (capacity uint))
  (let
    (
      (event-data (unwrap! (map-get? events { event-id: event-id }) err-not-found))
      (speaker-data (unwrap! (map-get? speakers { event-id: event-id, speaker: tx-sender }) err-unauthorized))
      (new-session-id (+ (var-get session-id-nonce) u1))
    )
    (asserts! (get is-active event-data) err-event-not-active)
    
    (map-set sessions
      { session-id: new-session-id }
      {
        event-id: event-id,
        speaker: tx-sender,
        title: title,
        description: description,
        start-time: start-time,
        duration-minutes: duration-minutes,
        track: track,
        capacity: capacity,
        registered-count: u0,
        recording-url: u""
      }
    )
    
    (map-set speakers
      { event-id: event-id, speaker: tx-sender }
      (merge speaker-data {
        total-sessions: (+ (get total-sessions speaker-data) u1)
      })
    )
    
    (var-set session-id-nonce new-session-id)
    (ok new-session-id)
  )
)

;; Purchase ticket
(define-public (purchase-ticket (event-id uint) (ticket-type (string-ascii 20)))
  (let
    (
      (event-data (unwrap! (map-get? events { event-id: event-id }) err-not-found))
      (revenue-data (unwrap! (map-get? event-revenue { event-id: event-id }) err-not-found))
      (new-ticket-id (+ (var-get ticket-id-nonce) u1))
      (price (get ticket-price event-data))
    )
    (asserts! (get is-active event-data) err-event-not-active)
    (asserts! (< (get tickets-sold event-data) (get max-attendees event-data)) err-ticket-sold-out)
    
    (try! (stx-transfer? price tx-sender (get organizer event-data)))
    
    (map-set tickets
      { ticket-id: new-ticket-id }
      {
        event-id: event-id,
        owner: tx-sender,
        ticket-type: ticket-type,
        purchased-at: stacks-block-height,
        checked-in: false,
        check-in-time: u0
      }
    )
    
    (map-set events
      { event-id: event-id }
      (merge event-data {
        tickets-sold: (+ (get tickets-sold event-data) u1)
      })
    )
    
    (map-set event-revenue
      { event-id: event-id }
      (merge revenue-data {
        total-ticket-sales: (+ (get total-ticket-sales revenue-data) price),
        pending: (+ (get pending revenue-data) price)
      })
    )
    
    (var-set ticket-id-nonce new-ticket-id)
    (ok new-ticket-id)
  )
)

;; Check-in attendee
(define-public (check-in (ticket-id uint))
  (let
    (
      (ticket-data (unwrap! (map-get? tickets { ticket-id: ticket-id }) err-not-found))
    )
    (asserts! (is-eq (get owner ticket-data) tx-sender) err-unauthorized)
    (asserts! (not (get checked-in ticket-data)) err-already-registered)
    
    (map-set tickets
      { ticket-id: ticket-id }
      (merge ticket-data {
        checked-in: true,
        check-in-time: stacks-block-height
      })
    )
    (ok true)
  )
)

;; Register for session
(define-public (register-for-session (session-id uint))
  (let
    (
      (session-data (unwrap! (map-get? sessions { session-id: session-id }) err-not-found))
    )
    (asserts! (< (get registered-count session-data) (get capacity session-data)) err-ticket-sold-out)
    
    (map-set attendee-sessions
      { session-id: session-id, attendee: tx-sender }
      {
        registered: true,
        attended: false,
        feedback-rating: u0
      }
    )
    
    (map-set sessions
      { session-id: session-id }
      (merge session-data {
        registered-count: (+ (get registered-count session-data) u1)
      })
    )
    (ok true)
  )
)

;; Add sponsor
(define-public (add-sponsor (event-id uint) (name (string-utf8 100)) (tier uint)
                           (amount uint) (logo-url (string-utf8 200)) (website (string-utf8 200)))
  (let
    (
      (event-data (unwrap! (map-get? events { event-id: event-id }) err-not-found))
      (revenue-data (unwrap! (map-get? event-revenue { event-id: event-id }) err-not-found))
    )
    (asserts! (get is-active event-data) err-event-not-active)
    (asserts! (and (>= tier tier-bronze) (<= tier tier-platinum)) err-invalid-tier)
    
    (try! (stx-transfer? amount tx-sender (get organizer event-data)))
    
    (map-set sponsors
      { event-id: event-id, sponsor: tx-sender }
      {
        name: name,
        tier: tier,
        amount-paid: amount,
        logo-url: logo-url,
        website: website,
        registered-at: stacks-block-height
      }
    )
    
    (map-set event-revenue
      { event-id: event-id }
      (merge revenue-data {
        total-sponsor-revenue: (+ (get total-sponsor-revenue revenue-data) amount),
        pending: (+ (get pending revenue-data) amount)
      })
    )
    (ok true)
  )
)

;; Record attendance
(define-public (record-attendance (session-id uint) (attendee principal))
  (let
    (
      (session-data (unwrap! (map-get? sessions { session-id: session-id }) err-not-found))
      (attendance (unwrap! (map-get? attendee-sessions { session-id: session-id, attendee: attendee }) err-not-found))
    )
    (asserts! (is-eq (get speaker session-data) tx-sender) err-unauthorized)
    
    (map-set attendee-sessions
      { session-id: session-id, attendee: attendee }
      (merge attendance { attended: true })
    )
    (ok true)
  )
)
