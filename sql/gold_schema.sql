use yt_videos;
/*
fact_trending_videos(video_key,trending_date,views,likes, dislikes, comment_count,country_id)
dim_video(title, channel_title, published_date,published_time, category_title,comments_disabled, ratings_disabled, 
video_error_or_removed)
dim_geo(country_id,country)
*/

drop table IF EXISTS dim_videos;

CREATE TABLE dim_videos (
    video_key varchar(11) Primary key,
    title varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
    channel_title VARCHAR(150) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
    published_date date,
    published_time time,
    category_id int,
    comments_disabled varchar(10),
    ratings_disabled varchar(10),
    video_error_or_removed varchar(10),
    is_valid bool default True
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_unicode_ci;

drop table IF EXISTS dim_geo;

CREATE TABLE dim_geo (
    geo_id int AUTO_INCREMENT primary key,
    country varchar(100) not null unique
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_unicode_ci;

DROP TABLE IF EXISTS fact_trending_videos;

CREATE TABLE fact_trending_videos (
    trending_video_id INT AUTO_INCREMENT PRIMARY KEY,
    video_key VARCHAR(11),
    geo_id INT,
    trending_date DATE,
    views INT,
    likes INT,
    dislikes INT,
    comment_count INT,
    CONSTRAINT fk_dim_video FOREIGN KEY (video_key) REFERENCES dim_videos (video_key),
    CONSTRAINT fk_dim_geo FOREIGN KEY (geo_id) REFERENCES dim_geo (geo_id),
    CONSTRAINT unique_trending_video UNIQUE (
        video_key,
        geo_id,
        trending_date
    )
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_unicode_ci;