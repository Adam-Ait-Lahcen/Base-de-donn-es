
				-- Part 4 : Partitioning

USE rlms_perf;
-- 15
-- a

CREATE TABLE ReservationPa (
    resId INT PRIMARY KEY,
    submissionTS TIMESTAMP NOT NULL,
    plannedStart DATETIME NOT NULL,
    plannedEnd TIMESTAMP NOT NULL,
    purpose VARCHAR(255) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'Pending',
    madeByPid INT NOT NULL,
    projectCode VARCHAR(50) NOT NULL,
    approverPid INT,
    FOREIGN KEY (madeByPid) REFERENCES Person(pid),
    FOREIGN KEY (projectCode) REFERENCES ResearchProject(code),
    FOREIGN KEY (approverPid) REFERENCES Person(pid) ON DELETE SET NULL
)

PARTITION BY RANGE COLUMNS (plannedStart) (
    PARTITION p2025q1 VALUES LESS THAN ('2025-04-01'),
    PARTITION p2025q2 VALUES LESS THAN ('2025-07-01'),
    PARTITION p2025q3 VALUES LESS THAN ('2025-10-01'),
    PARTITION p2025q4 VALUES LESS THAN ('2026-01-01'),
    PARTITION p2026q1 VALUES LESS THAN ('2026-04-01'),
    PARTITION p2026q2 VALUES LESS THAN ('2026-07-01'),
    PARTITION p2026q3 VALUES LESS THAN ('2026-10-01'),
    PARTITION p2026q4 VALUES LESS THAN ('2027-01-01'),
    PARTITION pmax VALUES LESS THAN (MAXVALUE)
);
-- error: Error Code: 1506. Foreign keys are not yet supported in conjunction with partitioning
-- b
CREATE TABLE ReservationPb (
    resId INT,
    submissionTS TIMESTAMP NOT NULL,
    plannedStart DATETIME NOT NULL,
    plannedEnd TIMESTAMP NOT NULL,
    purpose VARCHAR(255) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'Pending',
    madeByPid INT NOT NULL,
    projectCode VARCHAR(50) NOT NULL,
    approverPid INT,
    PRIMARY KEY (resId, plannedStart),
    FOREIGN KEY (madeByPid) REFERENCES Person(pid),
    FOREIGN KEY (projectCode) REFERENCES ResearchProject(code),
    FOREIGN KEY (approverPid) REFERENCES Person(pid) ON DELETE SET NULL
)
PARTITION BY RANGE COLUMNS (plannedStart) (
    PARTITION p2025q1 VALUES LESS THAN ('2025-04-01'),
    PARTITION p2025q2 VALUES LESS THAN ('2025-07-01'),
    PARTITION p2025q3 VALUES LESS THAN ('2025-10-01'),
    PARTITION p2025q4 VALUES LESS THAN ('2026-01-01'),
    PARTITION p2026q1 VALUES LESS THAN ('2026-04-01'),
    PARTITION p2026q2 VALUES LESS THAN ('2026-07-01'),
    PARTITION p2026q3 VALUES LESS THAN ('2026-10-01'),
    PARTITION p2026q4 VALUES LESS THAN ('2027-01-01'),
    PARTITION pmax VALUES LESS THAN (MAXVALUE)
);
-- error: Error Code: 1506. Foreign keys are not yet supported in conjunction with partitioning
-- c

CREATE TABLE ReservationP (
    resId INT,
    submissionTS TIMESTAMP NOT NULL,
    plannedStart DATETIME NOT NULL,
    plannedEnd TIMESTAMP NOT NULL,
    purpose VARCHAR(255) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'Pending',
    madeByPid INT NOT NULL,
    projectCode VARCHAR(50) NOT NULL,
    approverPid INT,
    PRIMARY KEY (resId, plannedStart)
)
PARTITION BY RANGE COLUMNS (plannedStart) (
    PARTITION p2025q1 VALUES LESS THAN ('2025-04-01'),
    PARTITION p2025q2 VALUES LESS THAN ('2025-07-01'),
    PARTITION p2025q3 VALUES LESS THAN ('2025-10-01'),
    PARTITION p2025q4 VALUES LESS THAN ('2026-01-01'),
    PARTITION p2026q1 VALUES LESS THAN ('2026-04-01'),
    PARTITION p2026q2 VALUES LESS THAN ('2026-07-01'),
    PARTITION p2026q3 VALUES LESS THAN ('2026-10-01'),
    PARTITION p2026q4 VALUES LESS THAN ('2027-01-01'),
    PARTITION pmax VALUES LESS THAN (MAXVALUE)
);
-- The table was successfully created after retaining the composite primary key and removing all foreign keys.
-- Implication for data integrity: Partitioned MySQL tables cannot enforce foreign-key relationships through these constraints.

-- filling the table
INSERT INTO ReservationP SELECT * FROM Reservation WHERE resId BETWEEN 1 AND 200000; -- 15.375 sec
INSERT INTO ReservationP SELECT * FROM Reservation WHERE resId BETWEEN 200001 AND 400000; -- 14.937 sec
INSERT INTO ReservationP SELECT * FROM Reservation WHERE resId BETWEEN 400001 AND 600000; -- 15.594 sec
INSERT INTO ReservationP SELECT * FROM Reservation WHERE resId BETWEEN 600001 AND 800000; -- 15.328 sec
INSERT INTO ReservationP SELECT * FROM Reservation WHERE resId BETWEEN 800001 AND 1000000; -- 16.625 sec
INSERT INTO ReservationP SELECT * FROM Reservation WHERE resId BETWEEN 1000001 AND 1200000; -- 16.578 sec
-- the query kept failing without the limit on the range it took 94.437 sec in total

-- 16
EXPLAIN 
SELECT COUNT(*) 
FROM ReservationP 
WHERE plannedStart >= '2026-07-01' AND plannedStart < '2026-10-01';
-- the partitions column: p2026q3, duration/fetch 0.109sec/0.000sec

SELECT COUNT(*) 
FROM Reservation IGNORE INDEX(ix_cover)
WHERE plannedStart >= '2026-07-01' AND plannedStart < '2026-10-01';
-- it took 2.578 sec/0.000sec considerably longer than the partitioned one

EXPLAIN
SELECT COUNT(*)
FROM ReservationP
WHERE MONTH(plannedStart) = 9;
-- partitions accessed: p2025q1,p2025q2,p2025q3,p2025q4,p2026q1,p2026q2,p2026q3,p2026q4,pmax
-- partition pruning works best when the predicate directly compares the partitioning column against constants or ranges. 
-- Applying a function such as MONTH() to that column prevents MySQL from directly using the range boundaries in the usual way.
-- In general, avoid using functions on the partitioning column if you want the partitions pruning works

-- 17
SELECT
    PARTITION_NAME,
    TABLE_ROWS
FROM information_schema.PARTITIONS
WHERE TABLE_SCHEMA = 'rlms_perf'
  AND TABLE_NAME = 'ReservationP';
ANALYZE TABLE ReservationP;
-- the first estimates and the second are different after running the ANALYZE
-- InnoDB's TABLE_ROWS values are estimates, not guaranteed exact counts. Statistics can be stale or inaccurate, 
-- which is why a DBA should not blindly trust optimizer estimates.

-- 18
-- a
SET SQL_SAFE_UPDATES = 0;
DELETE FROM ReservationP WHERE plannedStart < '2025-04-01'; -- time: 5.781 sec

INSERT INTO ReservationP
SELECT * FROM Reservation
WHERE plannedStart < '2025-04-01'; -- time: 16.343 sec

-- b
ALTER TABLE ReservationP DROP PARTITION p2025q1; -- time: 0.296 sec
-- This operation is much cheaper because MySQL discards the entire partition rather than finding and deleting individual 
-- rows and maintaining indexes row by row.