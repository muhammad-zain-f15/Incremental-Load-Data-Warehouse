# silver layer schema
CREATE TABLE clean_videos
(
	video_key varchar(11),
    title varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
	channel_title VARCHAR(150) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
    trending_date date,
    published_date date,
    published_time time,
    category_id int,
	views int,
	likes int,
	dislikes int,
	comment_count int,
    comments_disabled varchar(10),
    ratings_disabled varchar(10),
    video_error_or_removed varchar(10),
    country varchar(20)
)ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE clean_categories (
    id int,
    category_name varchar(150)
);

