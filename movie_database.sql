--
-- PostgreSQL database dump
--


-- Dumped from database version 16.10
-- Dumped by pg_dump version 16.10

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: clean_user_data(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.clean_user_data() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    NEW.email := LOWER(NEW.email);
    IF NEW.display_name IS NULL OR NEW.display_name = '' THEN
        NEW.display_name := NEW.username;
    END IF;
    RETURN NEW;
END;
$$;


ALTER FUNCTION public.clean_user_data() OWNER TO postgres;

--
-- Name: favori_tur_bul(integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.favori_tur_bul(p_user_id integer) RETURNS character varying
    LANGUAGE plpgsql
    AS $$
DECLARE
    favori_tur_adi VARCHAR; -- Sonucu tutacak değişken
BEGIN
    -- 1. Kullanıcının izlediği filmlerin türlerini say ve en çok izleneni bul
    SELECT g.name INTO favori_tur_adi
    FROM watch_history w
    JOIN film_genre fg ON w.film_id = fg.film_id
    JOIN genre g ON fg.genre_id = g.genre_id
    WHERE w.user_id = p_user_id
    GROUP BY g.name
    ORDER BY COUNT(*) DESC -- En çok tekrar edeni üste al
    LIMIT 1; -- Sadece 1 tanesini (zirvedekini) al

    -- 2. Eğer hiç veri yoksa (NULL ise) varsayılan mesaj döndür
    IF favori_tur_adi IS NULL THEN
        RETURN 'Henüz İzleme Yok';
    ELSE
        RETURN favori_tur_adi;
    END IF;
END;
$$;


ALTER FUNCTION public.favori_tur_bul(p_user_id integer) OWNER TO postgres;

--
-- Name: film_basari_durumu(double precision); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.film_basari_durumu(puan double precision) RETURNS character varying
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF puan >= 9 THEN
        RETURN 'Efsane (Masterpiece)';
    ELSIF puan >= 7 THEN
        RETURN 'İyi (Good)';
    ELSIF puan >= 5 THEN
        RETURN 'Ortalama (Average)';
    ELSE
        RETURN 'İzlenmez (Poor)';
    END IF;
END;
$$;


ALTER FUNCTION public.film_basari_durumu(puan double precision) OWNER TO postgres;

--
-- Name: film_oner_favori_ture_gore(integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.film_oner_favori_ture_gore(p_user_id integer) RETURNS character varying
    LANGUAGE plpgsql
    AS $$
DECLARE
    favori_tur_id INT;       -- Kullanıcının sevdiği türün ID'si
    favori_tur_adi VARCHAR;  -- Kullanıcının sevdiği türün Adı
    onerilen_film VARCHAR;   -- Sonuçta önereceğimiz film
BEGIN
    -- ADIM 1: Önce kullanıcının favori türünü (ID ve Ad olarak) buluyoruz
    SELECT fg.genre_id, g.name 
    INTO favori_tur_id, favori_tur_adi
    FROM watch_history w
    JOIN film_genre fg ON w.film_id = fg.film_id
    JOIN genre g ON fg.genre_id = g.genre_id
    WHERE w.user_id = p_user_id
    GROUP BY fg.genre_id, g.name
    ORDER BY COUNT(*) DESC
    LIMIT 1;

    -- Eğer kullanıcı hiç film izlememişse:
    IF favori_tur_id IS NULL THEN
        RETURN 'Öneri Yapılamıyor (İzleme Geçmişi Yok)';
    END IF;

    -- ADIM 2: O türdeki en yüksek puanlı ve İZLENMEMİŞ filmi buluyoruz
    SELECT f.title INTO onerilen_film
    FROM film f
    JOIN film_genre fg ON f.film_id = fg.film_id
    WHERE fg.genre_id = favori_tur_id -- Favori türde olsun
    AND f.film_id NOT IN (            -- Ama daha önce izlenmemiş olsun
        SELECT film_id FROM watch_history WHERE user_id = p_user_id
    )
    ORDER BY f.avg_rating DESC        -- En yüksek puanlıyı getir
    LIMIT 1;

    -- ADIM 3: Sonucu döndür
    IF onerilen_film IS NOT NULL THEN
        RETURN 'Favori Türünüz: ' || favori_tur_adi || ' -> Önerimiz: ' || onerilen_film;
    ELSE
        RETURN 'Favori türünüzde (' || favori_tur_adi || ') izlemediğiniz film kalmadı!';
    END IF;
END;
$$;


ALTER FUNCTION public.film_oner_favori_ture_gore(p_user_id integer) OWNER TO postgres;

--
-- Name: spam_engelleme(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.spam_engelleme() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
	IF exists (SELECT * from review
	WHERE user_id=NEW.user_id
	AND film_id=NEW.film_id)THEN
	RAISE EXCEPTION 'HATA: Bir filme sadece bir kez yorum yapabilirsiniz! Puanınızı güncellemeyi deneyin.';
    END IF;
	RETURN NEW;
END;
$$;


ALTER FUNCTION public.spam_engelleme() OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: actor; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.actor (
    actor_id integer NOT NULL,
    name character varying(100) NOT NULL,
    birth_date date,
    nation character varying(50)
);


ALTER TABLE public.actor OWNER TO postgres;

--
-- Name: actor_actor_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.actor_actor_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.actor_actor_id_seq OWNER TO postgres;

--
-- Name: actor_actor_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.actor_actor_id_seq OWNED BY public.actor.actor_id;


--
-- Name: director; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.director (
    director_id integer NOT NULL,
    name character varying(100) NOT NULL,
    birth_date date,
    nation character varying(50)
);


ALTER TABLE public.director OWNER TO postgres;

--
-- Name: director_director_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.director_director_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.director_director_id_seq OWNER TO postgres;

--
-- Name: director_director_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.director_director_id_seq OWNED BY public.director.director_id;


--
-- Name: film; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.film (
    film_id integer NOT NULL,
    title character varying(150) NOT NULL,
    release_year integer NOT NULL,
    duration_mins integer,
    avg_rating double precision DEFAULT 0,
    review_count integer DEFAULT 0,
    total_watch integer DEFAULT 0,
    director_id integer,
    language_id integer
);


ALTER TABLE public.film OWNER TO postgres;

--
-- Name: film_actor; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.film_actor (
    film_id integer NOT NULL,
    actor_id integer NOT NULL,
    role_name character varying(100)
);


ALTER TABLE public.film_actor OWNER TO postgres;

--
-- Name: film_film_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.film_film_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.film_film_id_seq OWNER TO postgres;

--
-- Name: film_film_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.film_film_id_seq OWNED BY public.film.film_id;


--
-- Name: film_genre; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.film_genre (
    film_id integer NOT NULL,
    genre_id integer NOT NULL
);


ALTER TABLE public.film_genre OWNER TO postgres;

--
-- Name: film_stats; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.film_stats (
    film_id integer NOT NULL,
    avg_rating double precision DEFAULT 0,
    review_count integer DEFAULT 0,
    total_watchings integer DEFAULT 0
);


ALTER TABLE public.film_stats OWNER TO postgres;

--
-- Name: genre; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.genre (
    genre_id integer NOT NULL,
    name character varying(50) NOT NULL,
    description text
);


ALTER TABLE public.genre OWNER TO postgres;

--
-- Name: genre_genre_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.genre_genre_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.genre_genre_id_seq OWNER TO postgres;

--
-- Name: genre_genre_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.genre_genre_id_seq OWNED BY public.genre.genre_id;


--
-- Name: guest_user; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.guest_user (
    user_id integer NOT NULL,
    session_duration_mins integer DEFAULT 60,
    temp_access_code character varying(50)
);


ALTER TABLE public.guest_user OWNER TO postgres;

--
-- Name: language; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.language (
    language_id integer NOT NULL,
    name character varying(50) NOT NULL
);


ALTER TABLE public.language OWNER TO postgres;

--
-- Name: language_language_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.language_language_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.language_language_id_seq OWNER TO postgres;

--
-- Name: language_language_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.language_language_id_seq OWNED BY public.language.language_id;


--
-- Name: user_account; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.user_account (
    user_id integer NOT NULL,
    username character varying(50) NOT NULL,
    email character varying(100) NOT NULL,
    display_name character varying(100),
    join_date date DEFAULT CURRENT_DATE
);


ALTER TABLE public.user_account OWNER TO postgres;

--
-- Name: watch_history; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.watch_history (
    watch_id integer NOT NULL,
    user_id integer NOT NULL,
    film_id integer NOT NULL,
    watch_date timestamp without time zone DEFAULT now(),
    watch_duration_mins integer
);


ALTER TABLE public.watch_history OWNER TO postgres;

--
-- Name: pasif_kullanici_alarmi; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.pasif_kullanici_alarmi AS
 SELECT u.username AS "Kullanıcı",
    u.email AS "E-Posta",
    max(w.watch_date) AS "Son İzleme Tarihi",
    (CURRENT_DATE - date(max(w.watch_date))) AS "Gelmeyeli Kaç Gün Oldu"
   FROM (public.user_account u
     JOIN public.watch_history w ON ((u.user_id = w.user_id)))
  GROUP BY u.user_id, u.username, u.email
 HAVING ((CURRENT_DATE - date(max(w.watch_date))) > 90)
  ORDER BY (CURRENT_DATE - date(max(w.watch_date))) DESC;


ALTER VIEW public.pasif_kullanici_alarmi OWNER TO postgres;

--
-- Name: review; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.review (
    review_id integer NOT NULL,
    user_id integer NOT NULL,
    film_id integer NOT NULL,
    rating integer,
    comment_text text,
    review_date timestamp without time zone DEFAULT now(),
    CONSTRAINT review_rating_check CHECK (((rating >= 1) AND (rating <= 10)))
);


ALTER TABLE public.review OWNER TO postgres;

--
-- Name: review_review_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.review_review_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.review_review_id_seq OWNER TO postgres;

--
-- Name: review_review_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.review_review_id_seq OWNED BY public.review.review_id;


--
-- Name: subscriber; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.subscriber (
    user_id integer NOT NULL,
    subscription_type character varying(20),
    start_date date DEFAULT CURRENT_DATE,
    end_date date,
    CONSTRAINT subscriber_subscription_type_check CHECK (((subscription_type)::text = ANY ((ARRAY['Premium'::character varying, 'Gold'::character varying, 'Standard'::character varying])::text[])))
);


ALTER TABLE public.subscriber OWNER TO postgres;

--
-- Name: user_account_user_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.user_account_user_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.user_account_user_id_seq OWNER TO postgres;

--
-- Name: user_account_user_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.user_account_user_id_seq OWNED BY public.user_account.user_id;


--
-- Name: watch_history_watch_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.watch_history_watch_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.watch_history_watch_id_seq OWNER TO postgres;

--
-- Name: watch_history_watch_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.watch_history_watch_id_seq OWNED BY public.watch_history.watch_id;


--
-- Name: yonetmen_karnesi; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.yonetmen_karnesi AS
 SELECT d.name AS "Yönetmen Adı",
    count(f.film_id) AS "Çektiği Film Sayısı",
    round((avg(f.avg_rating))::numeric, 1) AS "Ortalama Puanı"
   FROM (public.director d
     JOIN public.film f ON ((d.director_id = f.director_id)))
  GROUP BY d.director_id, d.name
  ORDER BY (count(f.film_id)) DESC;


ALTER VIEW public.yonetmen_karnesi OWNER TO postgres;

--
-- Name: yorum_akisi; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.yorum_akisi AS
 SELECT u.username AS "Kullanıcı",
    f.title AS "Film",
    r.rating AS "Verdiği Puan",
    r.comment_text AS "Yorumu",
    r.review_date AS "Tarih"
   FROM ((public.review r
     JOIN public.user_account u ON ((r.user_id = u.user_id)))
     JOIN public.film f ON ((r.film_id = f.film_id)))
  ORDER BY r.review_date DESC;


ALTER VIEW public.yorum_akisi OWNER TO postgres;

--
-- Name: actor actor_id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.actor ALTER COLUMN actor_id SET DEFAULT nextval('public.actor_actor_id_seq'::regclass);


--
-- Name: director director_id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.director ALTER COLUMN director_id SET DEFAULT nextval('public.director_director_id_seq'::regclass);


--
-- Name: film film_id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.film ALTER COLUMN film_id SET DEFAULT nextval('public.film_film_id_seq'::regclass);


--
-- Name: genre genre_id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.genre ALTER COLUMN genre_id SET DEFAULT nextval('public.genre_genre_id_seq'::regclass);


--
-- Name: language language_id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.language ALTER COLUMN language_id SET DEFAULT nextval('public.language_language_id_seq'::regclass);


--
-- Name: review review_id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.review ALTER COLUMN review_id SET DEFAULT nextval('public.review_review_id_seq'::regclass);


--
-- Name: user_account user_id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_account ALTER COLUMN user_id SET DEFAULT nextval('public.user_account_user_id_seq'::regclass);


--
-- Name: watch_history watch_id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.watch_history ALTER COLUMN watch_id SET DEFAULT nextval('public.watch_history_watch_id_seq'::regclass);


--
-- Data for Name: actor; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.actor (actor_id, name, birth_date, nation) FROM stdin;
22	Leonardo DiCaprio	1974-11-11	USA
23	Morgan Freeman	1937-06-01	USA
24	Brad Pitt	1963-12-18	USA
25	Natalie Portman	1981-06-09	Israel
26	Christian Bale	1974-01-30	UK
27	Uma Thurman	1970-04-29	USA
28	Keanu Reeves	1964-09-02	Canada
29	Hayden Christensen	1981-04-19	Canada
30	Cillian Murphy	1976-05-26	Ireland
31	Robert Downey JR	1965-04-04	USA
32	Rami Malek	1981-05-12	USA
33	John Travolta	1954-02-18	USA
34	Samuel L. Jackson	1948-12-21	USA
35	Laurence Fishburne	1961-07-30	USA
36	Carrie-Anne Moss	1967-08-21	Canada
37	Ken Watanabe	1959-10-21	Japan
38	Jack Nicholson	1937-04-22	USA
40	Shelley Duvall	1949-07-07	USA
39	Kemal Sunal	1944-11-11	TR
43	Fikret Kuşkan	1965-09-22	TR
42	Çetin Tekindor	1945-07-16	TR
41	Münir Özkul	1925-08-15	TR
\.


--
-- Data for Name: director; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.director (director_id, name, birth_date, nation) FROM stdin;
21	Quentin Tarantino	1963-03-27	USA
22	Christopher Nolan	1970-07-30	UK
23	Martin Scorsese	1942-11-17	USA
24	David Fincher	1962-08-28	ABD
25	Hayao Miyazaki	1941-01-05	Japan
26	George Lucas	1944-05-14	ABD
27	Stanley Kubrick	1928-07-26	ABD
28	Lana Wachowski	1965-06-21	ABD
29	Steven Spielberg	1946-12-18	USA
30	Francis Ford Coppola	1939-04-07	USA
31	Çağan Irmak	1970-04-04	TR
32	Ertem Eğilmez	1929-02-11	TR
\.


--
-- Data for Name: film; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.film (film_id, title, release_year, duration_mins, avg_rating, review_count, total_watch, director_id, language_id) FROM stdin;
33	Interstellar	2014	169	0	0	0	22	12
21	Pulp Fiction	1994	154	7	2	1	21	12
22	Inception	2010	148	10	2	4	22	12
23	Goodfellas	1990	146	8	1	1	23	12
24	Fight Club	1999	139	9	1	1	24	12
25	Spirited Away	2001	125	10	1	1	25	13
26	Star Wars: A New Hope	1977	121	7	1	1	26	12
27	The Shining	1980	146	8	1	1	27	12
28	The Matrix	1999	136	10	1	4	28	12
29	Schindlers List	1993	195	10	1	1	29	12
30	The Godfather	1972	175	10	1	5	30	12
31	Hababam Sınıfı	1975	87	10	1	1	32	20
32	Babam ve Oğlum	2005	108	9	1	1	31	20
\.


--
-- Data for Name: film_actor; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.film_actor (film_id, actor_id, role_name) FROM stdin;
21	33	Vincent Vega
21	34	Jules Winnfield
22	37	Saito
22	22	Dom Cobb
28	28	Neo
28	35	Morpheus
28	36	Trinity
24	24	Tyler Durden
27	38	Jack Torrence
27	40	Shelley Duvall
26	29	Anakin Skywalker
27	25	Padme
31	39	İnek Şaban
31	41	Mahmut Hoca
32	42	Hüseyin Efendi
32	43	Sadık
\.


--
-- Data for Name: film_genre; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.film_genre (film_id, genre_id) FROM stdin;
21	11
21	16
22	11
22	13
23	12
24	12
24	16
25	14
25	19
26	13
26	20
27	15
27	16
28	11
28	13
29	12
30	12
31	17
32	12
\.


--
-- Data for Name: film_stats; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.film_stats (film_id, avg_rating, review_count, total_watchings) FROM stdin;
21	9	1	1
22	10	1	1
23	8	1	1
24	9	1	1
25	10	1	1
26	7	1	1
27	8	1	1
28	10	1	1
29	10	1	1
30	10	1	1
31	9	1	1
32	8.5	1	1
\.


--
-- Data for Name: genre; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.genre (genre_id, name, description) FROM stdin;
11	Action	Aksiyon filmleri
12	Drama	Dram türü filmler
13	Sci-Fi	Bilim kurgu filmleri
14	Animation	Animasyon filmleri
15	Horror	Korku filmleri
16	Thriller	Gerilim filmleri
17	Comedy	Komedi filmleri
18	Romance	Romantik filmler
19	Fantasy	Fantastik filmler
20	Adventure	Macera filmleri
\.


--
-- Data for Name: guest_user; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.guest_user (user_id, session_duration_mins, temp_access_code) FROM stdin;
6	90	GUEST-1001
7	60	GUEST-1002
8	45	GUEST-1003
9	120	GUEST-1004
10	30	GUEST-1005
\.


--
-- Data for Name: language; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.language (language_id, name) FROM stdin;
12	English
13	Japanese
14	French
15	Spanish
16	German
17	Italian
18	Korean
19	Mandarin
20	Turkish
21	Russian
\.


--
-- Data for Name: review; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.review (review_id, user_id, film_id, rating, comment_text, review_date) FROM stdin;
1	1	21	9	Harika film!	2025-11-25 00:01:31.139118
2	2	22	10	Nolan yine döktürmüş.	2025-11-25 00:01:33.139118
3	3	23	8	Çok etkileyiciydi.	2025-11-25 00:01:35.139118
4	4	24	9	Efsane dövüş sahneleri.	2025-11-25 00:01:37.139118
5	5	25	10	Miyazaki yine büyüledi.	2025-11-25 00:01:39.139118
6	6	26	7	Klasik bir Star Wars deneyimi.	2025-11-25 00:01:41.139118
7	7	27	8	Psikolojik gerilim çok iyiydi.	2025-11-25 00:01:43.139118
8	8	28	10	Matrix bir başyapıt.	2025-11-25 00:01:45.139118
9	9	29	10	En iyi Spielberg filmlerinden.	2025-11-25 00:01:47.139118
10	10	30	10	Tarihin en iyi mafya filmi.	2025-11-25 00:01:49.139118
11	5	31	10	Yıllar geçse de eskimeyen efsane, her sahnesi ezberimizde.	2025-11-25 00:34:51.678878
12	4	32	9	Sadık'ın o son bakışı ve babasıyla sahnesi ciğerimizi söktü.	2025-11-25 00:34:53.678878
13	1	22	10	Dunyanın En iyi filmi	2025-11-25 00:57:57.659611
\.


--
-- Data for Name: subscriber; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.subscriber (user_id, subscription_type, start_date, end_date) FROM stdin;
1	Premium	2025-11-25	2026-01-01
3	Gold	2025-11-25	2025-12-30
5	Premium	2025-11-25	2026-05-20
2	Standard	2025-11-25	2025-07-01
4	Standard	2025-11-25	2025-09-15
\.


--
-- Data for Name: user_account; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.user_account (user_id, username, email, display_name, join_date) FROM stdin;
1	ege01	ege01@mail.com	Ege	2024-01-01
2	mert12	mert12@mail.com	Mert	2024-01-02
3	ayse34	ayse34@mail.com	Ayşe	2024-01-03
4	fatma56	fatma56@mail.com	Fatma	2024-01-04
5	halil13	halil13@mail.com	Halil	2024-01-05
6	selin90	selin90@mail.com	Selin	2024-01-06
7	can11	can11@mail.com	Can	2024-01-07
8	elif22	elif22@mail.com	Elif	2024-01-08
9	omer33	omer33@mail.com	Ömer	2024-01-09
10	zeynep44	zeynep44@mail.com	Zeynep	2024-01-10
12	  bozuk_kullanici  	test@email.com	  bozuk_kullanici  	2025-12-16
\.


--
-- Data for Name: watch_history; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.watch_history (watch_id, user_id, film_id, watch_date, watch_duration_mins) FROM stdin;
2	2	22	2025-11-25 00:24:42.274753	140
3	3	23	2025-11-25 19:03:42.274753	130
4	4	24	2025-11-25 19:07:42.274753	125
5	5	25	2025-11-25 21:24:42.274753	110
6	6	26	2025-11-25 15:56:42.274753	118
7	7	27	2025-11-25 18:49:42.274753	140
8	8	28	2025-11-25 13:15:42.274753	136
11	1	31	2025-11-25 00:36:10.968336	87
12	5	32	2025-11-25 00:36:10.968336	108
13	3	22	2025-12-02 20:16:36.574524	140
14	4	22	2025-12-02 20:16:36.574524	130
15	5	22	2025-12-02 20:16:36.574524	145
16	6	28	2025-12-02 20:20:23.757499	130
17	7	28	2025-12-02 20:20:23.757499	136
19	2	30	2025-12-02 20:20:23.757499	175
20	5	30	2025-12-02 20:20:23.757499	160
21	8	30	2025-12-02 20:20:23.757499	170
1	1	21	2024-11-25 03:00:42.274753	120
10	10	30	2024-11-25 20:12:42.274753	170
18	1	28	2024-12-02 20:20:23.757499	120
9	9	29	2024-11-25 23:01:42.274753	180
22	9	30	2023-12-02 20:20:23.757499	175
\.


--
-- Name: actor_actor_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.actor_actor_id_seq', 1, false);


--
-- Name: director_director_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.director_director_id_seq', 1, false);


--
-- Name: film_film_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.film_film_id_seq', 33, true);


--
-- Name: genre_genre_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.genre_genre_id_seq', 1, false);


--
-- Name: language_language_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.language_language_id_seq', 1, false);


--
-- Name: review_review_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.review_review_id_seq', 4, true);


--
-- Name: user_account_user_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.user_account_user_id_seq', 12, true);


--
-- Name: watch_history_watch_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.watch_history_watch_id_seq', 22, true);


--
-- Name: actor actor_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.actor
    ADD CONSTRAINT actor_pkey PRIMARY KEY (actor_id);


--
-- Name: director director_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.director
    ADD CONSTRAINT director_pkey PRIMARY KEY (director_id);


--
-- Name: film_actor film_actor_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.film_actor
    ADD CONSTRAINT film_actor_pkey PRIMARY KEY (film_id, actor_id);


--
-- Name: film_genre film_genre_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.film_genre
    ADD CONSTRAINT film_genre_pkey PRIMARY KEY (film_id, genre_id);


--
-- Name: film film_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.film
    ADD CONSTRAINT film_pkey PRIMARY KEY (film_id);


--
-- Name: film_stats film_stats_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.film_stats
    ADD CONSTRAINT film_stats_pkey PRIMARY KEY (film_id);


--
-- Name: genre genre_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.genre
    ADD CONSTRAINT genre_pkey PRIMARY KEY (genre_id);


--
-- Name: guest_user guest_user_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.guest_user
    ADD CONSTRAINT guest_user_pkey PRIMARY KEY (user_id);


--
-- Name: language language_name_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.language
    ADD CONSTRAINT language_name_key UNIQUE (name);


--
-- Name: language language_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.language
    ADD CONSTRAINT language_pkey PRIMARY KEY (language_id);


--
-- Name: review review_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.review
    ADD CONSTRAINT review_pkey PRIMARY KEY (review_id);


--
-- Name: subscriber subscriber_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.subscriber
    ADD CONSTRAINT subscriber_pkey PRIMARY KEY (user_id);


--
-- Name: film unique_film; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.film
    ADD CONSTRAINT unique_film UNIQUE (title, release_year);


--
-- Name: user_account user_account_email_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_account
    ADD CONSTRAINT user_account_email_key UNIQUE (email);


--
-- Name: user_account user_account_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_account
    ADD CONSTRAINT user_account_pkey PRIMARY KEY (user_id);


--
-- Name: user_account user_account_username_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.user_account
    ADD CONSTRAINT user_account_username_key UNIQUE (username);


--
-- Name: watch_history watch_history_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.watch_history
    ADD CONSTRAINT watch_history_pkey PRIMARY KEY (watch_id);


--
-- Name: user_account trg_user_standardization; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_user_standardization BEFORE INSERT ON public.user_account FOR EACH ROW EXECUTE FUNCTION public.clean_user_data();


--
-- Name: review yorum_spam_kontrol; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER yorum_spam_kontrol BEFORE INSERT ON public.review FOR EACH ROW EXECUTE FUNCTION public.spam_engelleme();


--
-- Name: film_actor film_actor_actor_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.film_actor
    ADD CONSTRAINT film_actor_actor_id_fkey FOREIGN KEY (actor_id) REFERENCES public.actor(actor_id) ON DELETE CASCADE;


--
-- Name: film_actor film_actor_film_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.film_actor
    ADD CONSTRAINT film_actor_film_id_fkey FOREIGN KEY (film_id) REFERENCES public.film(film_id) ON DELETE CASCADE;


--
-- Name: film film_director_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.film
    ADD CONSTRAINT film_director_id_fkey FOREIGN KEY (director_id) REFERENCES public.director(director_id) ON DELETE SET NULL;


--
-- Name: film_genre film_genre_film_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.film_genre
    ADD CONSTRAINT film_genre_film_id_fkey FOREIGN KEY (film_id) REFERENCES public.film(film_id) ON DELETE CASCADE;


--
-- Name: film_genre film_genre_genre_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.film_genre
    ADD CONSTRAINT film_genre_genre_id_fkey FOREIGN KEY (genre_id) REFERENCES public.genre(genre_id) ON DELETE CASCADE;


--
-- Name: film film_language_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.film
    ADD CONSTRAINT film_language_id_fkey FOREIGN KEY (language_id) REFERENCES public.language(language_id) ON DELETE SET NULL;


--
-- Name: film_stats film_stats_film_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.film_stats
    ADD CONSTRAINT film_stats_film_id_fkey FOREIGN KEY (film_id) REFERENCES public.film(film_id) ON DELETE CASCADE;


--
-- Name: guest_user guest_user_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.guest_user
    ADD CONSTRAINT guest_user_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.user_account(user_id) ON DELETE CASCADE;


--
-- Name: review review_film_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.review
    ADD CONSTRAINT review_film_id_fkey FOREIGN KEY (film_id) REFERENCES public.film(film_id) ON DELETE CASCADE;


--
-- Name: review review_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.review
    ADD CONSTRAINT review_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.user_account(user_id) ON DELETE CASCADE;


--
-- Name: subscriber subscriber_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.subscriber
    ADD CONSTRAINT subscriber_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.user_account(user_id) ON DELETE CASCADE;


--
-- Name: watch_history watch_history_film_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.watch_history
    ADD CONSTRAINT watch_history_film_id_fkey FOREIGN KEY (film_id) REFERENCES public.film(film_id) ON DELETE CASCADE;


--
-- Name: watch_history watch_history_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.watch_history
    ADD CONSTRAINT watch_history_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.user_account(user_id) ON DELETE CASCADE;


--
-- PostgreSQL database dump complete
--

\unrestrict 

