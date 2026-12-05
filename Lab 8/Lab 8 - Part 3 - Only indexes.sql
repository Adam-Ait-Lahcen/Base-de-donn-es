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

-- 12/ 
SHOW VARIABLES LIKE 'innodb_buffer_pool_size'; # returning the size of the buffer pool in bytes

SELECT index_name , ROUND (SUM( stat_value ) * 16384 / 1048576) AS sizeMB
FROM mysql . innodb_index_stats
WHERE database_name = 'rlms_perf'
AND table_name = 'reservation'
AND stat_name = 'size'
GROUP BY index_name ;

SELECT COUNT(*)
FROM information_schema.INNODB_BUFFER_PAGE
WHERE INDEX_NAME = 'ix_cover'; # counting number of pages for the index ix_cover in buffer pool 