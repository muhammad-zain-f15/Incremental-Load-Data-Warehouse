# load data into into dim_videos
DELIMITER //

CREATE PROCEDURE load_gold()
BEGIN
    INSERT INTO dim_videos
    (
    video_key,
        title,
        channel_title,
        published_date,
        published_time,
        category_id,
        comments_disabled,
        ratings_disabled,
        video_error_or_removed,
        last_seen_date
    )
    select distinct
        video_key,
        title,
        channel_title,
        published_date,
        published_time,
        category_id,
        comments_disabled,
        ratings_disabled,
        video_error_or_removed,
        trending_date
    from clean_videos s
    /*
    scd type 1 
    update columns (comments_disbaled, ratings_disabled,video_error_or_removed) if 
    video_key exist already
    */
    ON DUPLICATE KEY UPDATE
        category_id = IF(s.trending_date >= dim_videos.last_seen_date,
        s.category_id,dim_videos.category_id),
        comments_disabled = IF(s.trending_date >= dim_videos.last_seen_date,
        s.comments_disabled,dim_videos.comments_disabled),
        ratings_disabled = IF(s.trending_date >= dim_videos.last_seen_date,
        s.ratings_disabled,dim_videos.ratings_disabled),
        video_error_or_removed = IF(s.trending_date >= dim_videos.last_seen_date,
        s.video_error_or_removed,dim_videos.video_error_or_removed),
        last_seen_date = GREATEST( dim_videos.last_seen_date, s.trending_date );

    insert ignore into
        dim_geo (country)
    select distinct
        country
    from clean_videos;

    INSERT INTO fact_trending_videos(
    video_key,
    geo_id,
    trending_date,
    views,
    likes,
    dislikes,
    comment_count)
    select distinct
    video_key,
    geo_id,
    trending_date,
    views,
    likes,
    dislikes,
    comment_count
    from clean_videos c
    join dim_geo g 
    on c.country = g.country
    ON DUPLICATE KEY UPDATE
    views = case when not(fact_trending_videos.views <=> values(views)) 
            then values(views) else fact_trending_videos.views end,
    likes = case when not(fact_trending_videos.likes <=> values(likes)) 
            then values(likes) else fact_trending_videos.likes end,
    dislikes = case when not(fact_trending_videos.dislikes <=> values(dislikes)) 
            then values(dislikes) else fact_trending_videos.dislikes end,
    comment_count = case when not(fact_trending_videos.comment_count <=> values(comment_count)) 
            then values(comment_count) else fact_trending_videos.comment_count end;


end //

DELIMITER;