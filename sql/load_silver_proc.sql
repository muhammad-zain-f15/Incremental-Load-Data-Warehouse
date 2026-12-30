DELIMITER  //
CREATE PROCEDURE load_silver()
BEGIN
    truncate table clean_videos;
    INSERT into clean_videos
        select
        LEFT(
            REPLACE(
            REPLACE(
                TO_BASE64(UNHEX(SHA2(CONCAT_WS('|', trim(lower(title)), trim(lower(channel_title)), publish_time), 256))),
                '+', '-'
            ),
            '/', '_'
            ), 
            11
        ) AS video_key,
        trim(lower(title)) as title,
        trim(lower(channel_title)),
        trending_date,
        Date(
            STR_TO_DATE(
                publish_time,
                '%Y-%m-%dT%H:%i:%s.%fZ'
            )
        ) AS published_date,
        TIME(
            STR_TO_DATE(
                publish_time,
                '%Y-%m-%dT%H:%i:%s.%fZ'
            )
        ) AS published_time,
        category_id,
        views,
        likes,
        dislikes,
        comment_count,
        case
            when comments_disabled = '0' then 'No'
            else 'Yes'
        end as comments_disabled,
        case
            when ratings_disabled = '0' then 'No'
            else 'Yes'
        end as ratings_disabled,
        case
            when video_error_or_removed = '0' then 'No'
            else 'Yes'
        end as video_error_or_removed,
        country
    from bronze_videos;

end //

DELIMITER;


