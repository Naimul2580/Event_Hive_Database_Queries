-- Event Hive · queries.sql
-- Database: PostgreSQL
-- Tables used: users, events, bookings

-- Query 1
-- Booking history
-- Return the booking ID, attendee’s name, event ID, event title, ticket quantity, original booking total, and status for every booking. 
-- Include cancelled bookings and order by booking ID from lowest to highest.
select
  b.id as booking_id,
  u.name as attendee_name,
  e.id as event_id,
  e.title as event_title,
  b.tickets_booked,
  b.total_price,
  b.status
from
  bookings as b
  join users as u on u.id = b.attendee_id
  join events as e on e.id = b.event_id
order by
  b.id;

-- Query 2
-- Events with no booking history
-- Find events that have never received a booking. An event with only cancelled bookings still has booking history. Return the event ID, title, and category in ascending event ID order.
select
  e.id as event_id,
  title,
  category
from
  events as e
  left join bookings as b on b.event_id = e.id
where
  b.id is null
order by
  e.id;

-- Query 3
-- Available tech events
-- Find events in the tech category that have at least one available seat and start on or after 1 February 2027 at 09:00 in Dhaka (2027-02-01 09:00:00+06). 
-- Use this fixed cutoff even if you run the query on another day. Return the event ID, title, available seats, and price. Sort by start time, then event ID, both ascending.
select
  id as event_id,
  title,
  available_seats,
  price
from
  events
where
  category = 'tech'
  and available_seats >= 1
  and date >= '2027-02-01 09:00:00+06'
order by
  date asc,
  id asc;

-- Query 4
-- Ticket sales and revenue
-- Report only events with more than two confirmed bookings. 
-- For each qualifying event, show its ID, title, number of confirmed bookings, total tickets sold, and revenue from confirmed bookings. 
-- Keep events with the same title separate. Show the highest revenue first. If two events have the same revenue, show the smaller event ID first.
select
  e.id as event_id,
  e.title,
  count(b.id) as confirmed_bookings,
  sum(b.tickets_booked) as tickets_sold,
  sum(b.total_price) as revenue
from
  events as e
  join bookings as b on e.id = b.event_id
where
  status = 'confirmed'
group by
  e.id,
  e.title
having
  count(b.id) > 2
order by
  revenue desc,
  event_id asc;


