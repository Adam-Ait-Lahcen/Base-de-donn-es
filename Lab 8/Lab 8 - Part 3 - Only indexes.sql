				-- Part 3 : The Clinic Index

-- 8/
CREATE INDEX ix_status on Reservation(status);

-- 9/ 
DROP INDEX ix_status ON Reservation;

-- 10/ 
CREATE INDEX index1 ON Reservation(status,plannedStart);
DROP INDEX index1 ON Reservation;
CREATE INDEX index2 ON Reservation(plannedStart,status);
DROP INDEX index2 ON Reservation;

-- 11/
CREATE INDEX ix_cover ON Reservation (status , plannedStart , plannedEnd );

 
