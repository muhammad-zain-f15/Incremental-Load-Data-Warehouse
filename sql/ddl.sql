use yt_videos;
CREATE TABLE etl_run_log
(
    region varchar(100),
    batch_date date,
    rows_extracted int,
    rows_loaded int,
    rows_rejected int,
    started_at time,
    finished_at time,
    _error varchar(250)
);

select * from clean_videos;

delete from etl_run_log;
