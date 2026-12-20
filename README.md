# EventHive Event Booking System

## Project Overview
EventHive is a PostgreSQL database project for an event booking platform.  
It stores users (organizers and attendees), events and bookings and answers practical questions such as booking history, events with no booking history, available upcoming tech events and revenue earned from popular events.

The project shows relational design (primary keys, foreign keys, constraints) together with the four core SQL query types: joins, null checks, filtering and grouping.

---

## Design Considerations
- The database has three tables: `users`, `events`, and `bookings`.
- One organizer can create multiple events, one attendee can book the same event more than once and one event can be booked by many attendees.
- Roles (`attendee`, `organizer`) and booking statuses (`confirmed`, `cancelled`) use `CHECK` constraints.
- A booking stores its `total_price` as it was at booking time. A later change it into an event's ticket price does not alter past bookings.
- The number of `available_seats` for an event always stays between `0` and `total_seats`.
- Passwords are stored as bcrypt hashes, never as plain text.
- Every table has `created_at` and `updated_at` timestamps with `TIMESTAMPTZ` that fill in automatically using `now()`.
- All queries follow consistent SQL conventions and use short table aliases (`u`, `e`, `b`) to keep them readable.

---

## Database Tables

### Users Table
Stores the people who use EventHive (both organizers and attendees).

Attributes:
- `id` (Primary Key, auto-generated identity)
- `name` (`VARCHAR(100)`, required)
- `email` (`VARCHAR(100)`, Unique, required)
- `password` (`VARCHAR(255)`, required, hashed)
- `role` (`VARCHAR(20)`, `attendee` or `organizer`, default `attendee`)
- `created_at`, `updated_at` (`TIMESTAMPTZ`, default `now()`)

---

### Events Table
Stores the events created by organizers.

Attributes:
- `id` (Primary Key, auto-generated identity)
- `title` (`VARCHAR(100)`, required, not unique because multiple events can share a title)
- `description` (`TEXT`, required)
- `category` (`VARCHAR(50)`, required)
- `date` (`TIMESTAMPTZ`, required)
- `location` (`VARCHAR(255)`, required)
- `total_seats` (`INT`, greater than 0, required)
- `available_seats` (`INT`, between 0 and `total_seats`, required)
- `price` (`DECIMAL(10, 2)`, 0 or more, required)
- `organizer_id` (Foreign Key referencing `users.id`, required)
- `created_at`, `updated_at` (`TIMESTAMPTZ`, default `now()`)

---

### Bookings Table
Stores every booking made by an attendee for an event. It links `users` and `events`.

Attributes:
- `id` (Primary Key, auto-generated identity)
- `event_id` (Foreign Key referencing `events.id`, required)
- `attendee_id` (Foreign Key referencing `users.id`, required)
- `tickets_booked` (`INT`, at least 1, required)
- `total_price` (`DECIMAL(10, 2)`, 0 or more, fixed at booking time, required)
- `status` (`VARCHAR(20)`, `confirmed` or `cancelled`, default `confirmed`)
- `created_at`, `updated_at` (`TIMESTAMPTZ`, default `now()`)

---

## Table Relationships

| Relationship | Forward | Reverse | Meaning |
|---|:---:|:---:|---|
| Organizer → Events | 1:N | N:1 | A user (organizer) can create zero or more events. Each event belongs to one organizer. |
| Attendee → Bookings | 1:N | N:1 | A user (attendee) can make zero or more bookings. Each booking belongs to one attendee. |
| Event → Bookings | 1:N | N:1 | An event can have zero or more bookings. Each booking is for one event. |
| Attendees ↔ Events | M:N | M:N | An attendee can book many events and an event can be booked by many attendees. The `bookings` table sits in the middle and holds extra data such as ticket count, total price, and status. |

---

## ERD
[EventHive ERD](https://drawsql.app/teams/naimul-islam/diagrams/event-hive)

---

## queries.sql Explanation

All four queries are written in the `queries.sql` file, in order, and each one is labelled with a comment.

---

### Query 1: INNER JOIN (Booking History)
Requirement:  
Return the booking ID, attendee’s name, event ID, event title, ticket quantity, original booking total, and status for every booking. Include cancelled bookings and order by booking ID from lowest to highest.

Explanation:  
The `bookings` table (`b`) is joined to `users` (`u`) using `u.id = b.attendee_id` and to `events` (`e`) using `e.id = b.event_id`, both with `join` (INNER JOIN).  
It selects `b.id as booking_id`, `u.name as attendee_name`, `e.id as event_id`, `e.title as event_title`, `b.tickets_booked`, `b.total_price`, and `b.status`.  
Because there is no `where` filter, both confirmed and cancelled bookings are included. Due to the foreign key constraints, every booking matches a valid attendee and event. Finally, `order by b.id` sorts the rows from lowest to highest booking ID.

---

### Query 2: LEFT JOIN (Events with No Booking History)
Requirement:  
Find events that have never received a booking. An event with only cancelled bookings still has booking history. Return the event ID, title, and category in ascending event ID order.

Explanation:  
The `events` table (`e`) is placed on the left side of a `left join` with `bookings` (`b`) on `b.event_id = e.id`. This keeps every event in the intermediate result, leaving the booking columns `null` for events that have never been booked.  
The condition `where b.id is null` filters the result down to only those events with no matching row in `bookings`. Events that have only cancelled bookings still match a row in `bookings`, so they are excluded.  
It returns `e.id as event_id`, `title`, and `category`, sorted by `order by e.id` in ascending order.

---

### Query 3: WHERE (Available Tech Events)
Requirement:  
Find events in the `tech` category that have at least one available seat and start on or after 1 February 2027 at 09:00 in Dhaka (`2027-02-01 09:00:00+06`). Use this fixed cutoff even if you run the query on another day. Return the event ID, title, available seats, and price. Sort by start time, then event ID, both ascending.

Explanation:  
This query reads directly from the `events` table and combines three conditions using `where` and `and`: `category = 'tech'`, `available_seats >= 1`, and `date >= '2027-02-01 09:00:00+06'`.  
Any event that is not in the tech category, is sold out (`available_seats = 0`), or starts before the fixed Dhaka cutoff timestamp is filtered out.  
It returns `id as event_id`, `title`, `available_seats`, and `price`, sorted with `order by date asc, id asc`.

---

### Query 4: GROUP BY and HAVING (Ticket Sales and Revenue)
Requirement:  
Report only events with more than two confirmed bookings. For each qualifying event, show its ID, title, number of confirmed bookings, total tickets sold, and revenue from confirmed bookings. Keep events with the same title separate. Show the highest revenue first. If two events have the same revenue, show the smaller event ID first.

Explanation:  
The `events` table (`e`) is joined to `bookings` (`b`) using `join` on `e.id = b.event_id`.  
`where status = 'confirmed'` filters out cancelled bookings before grouping takes place, since `where` works on individual rows.  
`group by e.id, e.title` creates a separate group for each event, ensuring that two events sharing the same title (such as the two `SQL Bootcamp` events) are not merged together.  
It calculates `count(b.id) as confirmed_bookings`, `sum(b.tickets_booked) as tickets_sold`, and `sum(b.total_price) as revenue`.  
`having count(b.id) > 2` then removes any event group with two or fewer confirmed bookings, as `having` filters groups after aggregate calculations.  
Finally, `order by revenue desc, event_id asc` displays the highest revenue first and breaks ties using the smaller `event_id`.

---

## Key Features
- Clean three-table relational design with proper primary keys, foreign keys, and `CHECK` constraints
- Price snapshot (`total_price`) stored at booking time
- Use of `INNER JOIN`, `LEFT JOIN`, `WHERE`, `GROUP BY`, `HAVING`, `COUNT`, and `SUM`
- Queries tested in PostgreSQL against a sample dataset (**5 users**, **7 events**, **15 bookings**)

---

## Viva Video
[EventHive Viva Video](https://drive.google.com/drive/u/0/folders/1Cl5sNdUmUbSLrFfxQquUZBeSuGsfMlTH)

---

## Conclusion
EventHive shows how an event booking system can be modelled with three related PostgreSQL tables and queried effectively using joins, null/existence checks, filters, and grouped aggregate reports.
