
				-- PART 5 : Tablespaces :

-- 19
SHOW VARIABLES LIKE 'innodb_file_per_table'; -- it is on

SELECT FILE_NAME
FROM information_schema.FILES
WHERE FILE_NAME LIKE '%rlms_perf%';
-- reservationp is stored across multiple files according to the partitions we created confirming the lecture's statement
SELECT
    NAME,
    ROUND(FILE_SIZE / 1048576, 2) AS sizeMB
FROM information_schema.INNODB_TABLESPACES
WHERE NAME LIKE 'rlms_perf/%'
ORDER BY FILE_SIZE DESC;
-- Regarding storage consumption, the original Reservation tablespace occupied 204 MiB in Part 1, whereas its current size is 236 MiB.
-- The difference is 32 MiB, representing the estimated additional storage allocated since the baseline, mainly for the indexes created during the lab


-- 20

CREATE TABLESPACE rlms_arch
ADD DATAFILE 'rlms_arch.ibd' ENGINE = InnoDB ;

CREATE TABLE ReservationArchive2025Q1 (
resId INT PRIMARY KEY ,
plannedStart DATETIME NOT NULL ,
plannedEnd TIMESTAMP NOT NULL ,
status VARCHAR (20) NOT NULL ,
madeByPid INT NOT NULL
) TABLESPACE rlms_arch ;

INSERT INTO ReservationArchive2025Q1
SELECT resId , plannedStart , plannedEnd , status , madeByPid
FROM Reservation R WHERE R.plannedStart < '2025-04-01';

SELECT NAME , SPACE_TYPE
FROM information_schema.INNODB_TABLESPACES
WHERE NAME = 'rlms_arch'; -- name: rlms_arch type: general

ALTER TABLE ReservationP TABLESPACE rlms_arch;
-- error:  1478. InnoDB : A partitioned table is not allowed in a shared tablespace.
-- since reservationp is partitioned, it cannot be allowed in a shared tablespace as it is not allowed

-- 21
/*
In the RLMS archival scenario, the main motivation is **independent storage management and backup**. 
By placing archived reservations in a separate general tablespace, the archived data can be managed separately 
from the frequently updated operational tables. It also provides physical separation between active and archival data, 
which can help isolate workloads and optimize storage management.
 */
 