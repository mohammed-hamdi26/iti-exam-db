--
-- PostgreSQL database dump
--

\restrict 3Iy4kBm6Qwh8BgoSHUv9qEAraibeUdawdOSP5sRxrFA9hsW77vMH3A5LTWBiL0Q

-- Dumped from database version 18.3
-- Dumped by pg_dump version 18.3

-- Started on 2026-06-06 16:30:30

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- TOC entry 247 (class 1255 OID 16790)
-- Name: deletebranch(integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.deletebranch(IN p_branch_id integer)
    LANGUAGE plpgsql
    AS $$
BEGIN
 
    -- Check branch exists
    IF NOT EXISTS (
        SELECT 1 FROM Branch WHERE BranchID = p_branch_id
    ) THEN
        RAISE EXCEPTION 'Branch not found';
    END IF;
 
    DELETE FROM Branch
    WHERE BranchID = p_branch_id;
 
END;
$$;


ALTER PROCEDURE public.deletebranch(IN p_branch_id integer) OWNER TO postgres;

--
-- TOC entry 248 (class 1255 OID 16791)
-- Name: deleteoption(integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.deleteoption(IN p_option_id integer)
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Check option exists
    IF NOT EXISTS (
        SELECT 1 FROM OptionTable WHERE optionid = p_option_id
    ) THEN
        RAISE EXCEPTION 'Option not found';
    END IF;
 
    -- Block deletion if this option is the correct answer
    IF EXISTS (
        SELECT 1 FROM ModelAnswer WHERE correctoptionid = p_option_id
    ) THEN
        RAISE EXCEPTION 'Cannot delete this option â€” it is set as the correct answer. Update the model answer first';
    END IF;
 
    DELETE FROM OptionTable
    WHERE optionid = p_option_id;
END;
$$;


ALTER PROCEDURE public.deleteoption(IN p_option_id integer) OWNER TO postgres;

--
-- TOC entry 249 (class 1255 OID 16792)
-- Name: deletequestion(integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.deletequestion(IN p_question_id integer)
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Check question exists
    IF NOT EXISTS (
        SELECT 1 FROM Question WHERE questionid = p_question_id
    ) THEN
        RAISE EXCEPTION 'Question not found';
    END IF;
 
    DELETE FROM Question
    WHERE questionid = p_question_id;
END;
$$;


ALTER PROCEDURE public.deletequestion(IN p_question_id integer) OWNER TO postgres;

--
-- TOC entry 250 (class 1255 OID 16793)
-- Name: deletestudent(integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.deletestudent(IN p_student_id integer)
    LANGUAGE plpgsql
    AS $$
BEGIN
 
    -- Check student exists before trying to delete
    IF NOT EXISTS (
        SELECT 1 FROM Student WHERE StudentID = p_student_id
    ) THEN
        RAISE EXCEPTION 'Student not found';
    END IF;
 
    DELETE FROM Student
    WHERE StudentID = p_student_id;
 
END;
$$;


ALTER PROCEDURE public.deletestudent(IN p_student_id integer) OWNER TO postgres;

--
-- TOC entry 251 (class 1255 OID 16794)
-- Name: deletetrack(integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.deletetrack(IN p_track_id integer)
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Track WHERE trackid = p_track_id) THEN
        RAISE EXCEPTION 'Track not found';
    END IF;

    DELETE FROM Track WHERE trackid = p_track_id;
END;
$$;


ALTER PROCEDURE public.deletetrack(IN p_track_id integer) OWNER TO postgres;

--
-- TOC entry 309 (class 1255 OID 16997)
-- Name: fn_audit_studentanswer(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.fn_audit_studentanswer() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN

    INSERT INTO AuditLog
    (
        TableName,
        Operation,
        RecordID,
        ChangedBy,
        ChangedAt
    )
    VALUES
    (
        TG_TABLE_NAME,
        TG_OP,

        CASE
            WHEN TG_OP = 'DELETE'
            THEN OLD.AnswerID
            ELSE NEW.AnswerID
        END,

        CURRENT_USER,
        NOW()
    );

    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    ELSE
        RETURN NEW;
    END IF;

END;
$$;


ALTER FUNCTION public.fn_audit_studentanswer() OWNER TO postgres;

--
-- TOC entry 308 (class 1255 OID 16994)
-- Name: fn_auditlog(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.fn_auditlog() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN

    -- INSERT
    IF TG_OP = 'INSERT' THEN

        INSERT INTO AuditLog
        (
            TableName,
            Operation,
            RecordID,
            ChangedBy,
            ChangedAt
        )
        VALUES
        (
            TG_TABLE_NAME,
            TG_OP,
            NEW.QuestionID,
            CURRENT_USER,
            NOW()
        );

        RETURN NEW;

    END IF;


    -- UPDATE
    IF TG_OP = 'UPDATE' THEN

        INSERT INTO AuditLog
        (
            TableName,
            Operation,
            RecordID,
            ChangedBy,
            ChangedAt
        )
        VALUES
        (
            TG_TABLE_NAME,
            TG_OP,
            NEW.QuestionID,
            CURRENT_USER,
            NOW()
        );

        RETURN NEW;

    END IF;


    -- DELETE
    IF TG_OP = 'DELETE' THEN

        INSERT INTO AuditLog
        (
            TableName,
            Operation,
            RecordID,
            ChangedBy,
            ChangedAt
        )
        VALUES
        (
            TG_TABLE_NAME,
            TG_OP,
            OLD.QuestionID,
            CURRENT_USER,
            NOW()
        );

        RETURN OLD;

    END IF;

END;
$$;


ALTER FUNCTION public.fn_auditlog() OWNER TO postgres;

--
-- TOC entry 307 (class 1255 OID 16992)
-- Name: fn_lockmodelanswer(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.fn_lockmodelanswer() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN

    -- check if question already used in started exam
    IF EXISTS (
        SELECT 1
        FROM StudentExam se
        JOIN Exam e
            ON se.ExamID = e.ExamID
        JOIN ExamQuestion eq
            ON e.ExamID = eq.ExamID
        WHERE eq.QuestionID = OLD.QuestionID
    )
    THEN
        RAISE EXCEPTION
        'Cannot modify model answer. Exam already started.';
    END IF;

    RETURN OLD;
END;
$$;


ALTER FUNCTION public.fn_lockmodelanswer() OWNER TO postgres;

--
-- TOC entry 252 (class 1255 OID 16795)
-- Name: getallbranches(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.getallbranches() RETURNS TABLE(out_branchid integer, out_branchname character varying, out_location character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN
    RETURN QUERY
    SELECT 
        branchid, 
        branchname, 
        location
    FROM Branch
    ORDER BY branchname;
END;
$$;


ALTER FUNCTION public.getallbranches() OWNER TO postgres;

--
-- TOC entry 253 (class 1255 OID 16796)
-- Name: getallstudents(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.getallstudents() RETURNS TABLE(out_studentid integer, out_fullname character varying, out_email character varying, out_branchname character varying, out_trackname character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN
    RETURN QUERY
    SELECT
        s.studentid,
        s.fullname,
        s.email,
        b.branchname,
        t.trackname
    FROM Student s
    INNER JOIN Branch b ON s.branchid = b.branchid
    INNER JOIN Track  t ON s.trackid  = t.trackid
    ORDER BY s.studentid;
END;
$$;


ALTER FUNCTION public.getallstudents() OWNER TO postgres;

--
-- TOC entry 254 (class 1255 OID 16797)
-- Name: getalltracks(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.getalltracks() RETURNS TABLE(out_trackid integer, out_trackname character varying, out_branchname character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN
    RETURN QUERY
    SELECT t.trackid, t.trackname, b.branchname
    FROM Track t
    JOIN Branch b ON t.branchid = b.branchid
    ORDER BY b.branchname, t.trackname;
END;
$$;


ALTER FUNCTION public.getalltracks() OWNER TO postgres;

--
-- TOC entry 255 (class 1255 OID 16798)
-- Name: getbranchbyid(integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.getbranchbyid(p_branch_id integer) RETURNS TABLE(out_branchid integer, out_branchname character varying, out_location character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- 1. Check if the branch exists
    IF NOT EXISTS (
        SELECT 1 FROM Branch WHERE branchid = p_branch_id
    ) THEN
        RAISE EXCEPTION 'Branch with ID % not found', p_branch_id;
    END IF;

    -- 2. Return the branch data
    RETURN QUERY
    SELECT 
        branchid, 
        branchname, 
        location
    FROM Branch
    WHERE branchid = p_branch_id;
END;
$$;


ALTER FUNCTION public.getbranchbyid(p_branch_id integer) OWNER TO postgres;

--
-- TOC entry 256 (class 1255 OID 16799)
-- Name: getbranchwithstudentcount(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.getbranchwithstudentcount() RETURNS TABLE(out_branchid integer, out_branchname character varying, out_location character varying, out_totalstudents bigint)
    LANGUAGE plpgsql
    AS $$
BEGIN
    RETURN QUERY
    SELECT
        b.branchid,
        b.branchname,
        b.location,
        COUNT(s.studentid)
    FROM Branch b
    LEFT JOIN Student s ON b.branchid = s.branchid
    GROUP BY b.branchid, b.branchname, b.location
    ORDER BY b.branchname;
END;
$$;


ALTER FUNCTION public.getbranchwithstudentcount() OWNER TO postgres;

--
-- TOC entry 257 (class 1255 OID 16800)
-- Name: getbranchwithtrackcount(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.getbranchwithtrackcount() RETURNS TABLE(out_branchid integer, out_branchname character varying, out_location character varying, out_totaltracks bigint)
    LANGUAGE plpgsql
    AS $$
BEGIN
    RETURN QUERY
    SELECT
        b.branchid,
        b.branchname,
        b.location,
        COUNT(t.trackid)
    FROM Branch b
    LEFT JOIN Track t ON b.branchid = t.branchid
    GROUP BY b.branchid, b.branchname, b.location
    ORDER BY b.branchname;
END;
$$;


ALTER FUNCTION public.getbranchwithtrackcount() OWNER TO postgres;

--
-- TOC entry 268 (class 1255 OID 16801)
-- Name: getfullquestionwithoptions(integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.getfullquestionwithoptions(p_question_id integer) RETURNS TABLE(out_questionid integer, out_questiontext character varying, out_type character varying, out_optionid integer, out_optiontext character varying, out_orderno smallint, out_iscorrect boolean)
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Check question exists
    IF NOT EXISTS (
        SELECT 1 FROM Question WHERE questionid = p_question_id
    ) THEN
        RAISE EXCEPTION 'Question not found';
    END IF;
 
    RETURN QUERY
    SELECT
        q.questionid,
        q.questiontext,
        q.type,
        o.optionid,
        o.optiontext,
        o.orderno,
        CASE
            WHEN ma.correctoptionid = o.optionid THEN TRUE
            ELSE FALSE
        END
    FROM Question q
    JOIN OptionTable o  ON q.questionid = o.questionid
    LEFT JOIN ModelAnswer ma ON q.questionid = ma.questionid
    WHERE q.questionid = p_question_id
    ORDER BY o.orderno;
END;
$$;


ALTER FUNCTION public.getfullquestionwithoptions(p_question_id integer) OWNER TO postgres;

--
-- TOC entry 275 (class 1255 OID 16802)
-- Name: getmodelanswer(integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.getmodelanswer(p_question_id integer) RETURNS TABLE(out_modelanswerid integer, out_optionid integer, out_correctanswer character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Check question exists
    IF NOT EXISTS (
        SELECT 1 FROM Question WHERE questionid = p_question_id
    ) THEN
        RAISE EXCEPTION 'Question not found';
    END IF;
 
    RETURN QUERY
    SELECT
        ma.modelanswerid,
        o.optionid,
        o.optiontext
    FROM ModelAnswer ma
    JOIN OptionTable o ON ma.correctoptionid = o.optionid
    WHERE ma.questionid = p_question_id;
END;
$$;


ALTER FUNCTION public.getmodelanswer(p_question_id integer) OWNER TO postgres;

--
-- TOC entry 277 (class 1255 OID 16803)
-- Name: getoptionsbyquestion(integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.getoptionsbyquestion(p_question_id integer) RETURNS TABLE(out_optionid integer, out_optiontext character varying, out_orderno smallint)
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Check question exists
    IF NOT EXISTS (
        SELECT 1 FROM Question WHERE questionid = p_question_id
    ) THEN
        RAISE EXCEPTION 'Question not found';
    END IF;
 
    RETURN QUERY
    SELECT
        optionid,
        optiontext,
        orderno
    FROM OptionTable
    WHERE questionid = p_question_id
    ORDER BY orderno;
END;
$$;


ALTER FUNCTION public.getoptionsbyquestion(p_question_id integer) OWNER TO postgres;

--
-- TOC entry 278 (class 1255 OID 16804)
-- Name: getquestionbyid(integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.getquestionbyid(p_question_id integer) RETURNS TABLE(out_questionid integer, out_questiontext character varying, out_type character varying, out_coursename character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Check question exists
    IF NOT EXISTS (
        SELECT 1 FROM Question WHERE questionid = p_question_id
    ) THEN
        RAISE EXCEPTION 'Question not found';
    END IF;
 
    RETURN QUERY
    SELECT
        q.questionid,
        q.questiontext,
        q.type,
        c.coursename
    FROM Question q
    JOIN Course c ON q.courseid = c.courseid
    WHERE q.questionid = p_question_id;
END;
$$;


ALTER FUNCTION public.getquestionbyid(p_question_id integer) OWNER TO postgres;

--
-- TOC entry 279 (class 1255 OID 16805)
-- Name: getquestionsbycourse(integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.getquestionsbycourse(p_course_id integer) RETURNS TABLE(out_questionid integer, out_questiontext character varying, out_type character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Check course exists
    IF NOT EXISTS (
        SELECT 1 FROM Course WHERE courseid = p_course_id
    ) THEN
        RAISE EXCEPTION 'Course does not exist';
    END IF;
 
    RETURN QUERY
    SELECT
        questionid,
        questiontext,
        type
    FROM Question
    WHERE courseid = p_course_id
    ORDER BY type, questionid;
END;
$$;


ALTER FUNCTION public.getquestionsbycourse(p_course_id integer) OWNER TO postgres;

--
-- TOC entry 280 (class 1255 OID 16806)
-- Name: getquestionsbycourseandtype(integer, character varying); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.getquestionsbycourseandtype(p_course_id integer, p_type character varying) RETURNS TABLE(out_questionid integer, out_questiontext character varying, out_type character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Check course exists
    IF NOT EXISTS (
        SELECT 1 FROM Course WHERE courseid = p_course_id
    ) THEN
        RAISE EXCEPTION 'Course does not exist';
    END IF;
 
    -- Validate type
    IF p_type NOT IN ('MCQ', 'TF') THEN
        RAISE EXCEPTION 'Type must be MCQ or TF';
    END IF;
 
    RETURN QUERY
    SELECT
        questionid,
        questiontext,
        type
    FROM Question
    WHERE courseid = p_course_id
      AND type     = p_type
    ORDER BY questionid;
END;
$$;


ALTER FUNCTION public.getquestionsbycourseandtype(p_course_id integer, p_type character varying) OWNER TO postgres;

--
-- TOC entry 281 (class 1255 OID 16807)
-- Name: getstudentbyid(integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.getstudentbyid(p_student_id integer) RETURNS TABLE(out_studentid integer, out_fullname character varying, out_email character varying, out_branchname character varying, out_trackname character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Existence check
    IF NOT EXISTS (
        SELECT 1 FROM Student WHERE studentid = p_student_id
    ) THEN
        RAISE EXCEPTION 'Student with ID % not found', p_student_id;
    END IF;

    RETURN QUERY
    SELECT
        s.studentid,
        s.fullname,
        s.email,
        b.branchname,
        t.trackname
    FROM Student s
    INNER JOIN Branch b ON s.branchid = b.branchid
    INNER JOIN Track  t ON s.trackid  = t.trackid
    WHERE s.studentid = p_student_id;
END;
$$;


ALTER FUNCTION public.getstudentbyid(p_student_id integer) OWNER TO postgres;

--
-- TOC entry 282 (class 1255 OID 16808)
-- Name: getstudentexamhistory(integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.getstudentexamhistory(p_student_id integer) RETURNS TABLE(out_examname character varying, out_starttime timestamp without time zone, out_endtime timestamp without time zone, out_totalgrade numeric, out_maxpoints numeric)
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM Student WHERE studentid = p_student_id
    ) THEN
        RAISE EXCEPTION 'Student with ID % not found', p_student_id;
    END IF;

    RETURN QUERY
    SELECT
        e.examname,
        se.starttime,
        se.endtime,
        se.totalgrade,
        se.maxpoints
    FROM studentexam se
    INNER JOIN exam e ON se.examid = e.examid
    WHERE se.studentid = p_student_id
    ORDER BY se.starttime DESC;
END;
$$;


ALTER FUNCTION public.getstudentexamhistory(p_student_id integer) OWNER TO postgres;

--
-- TOC entry 283 (class 1255 OID 16809)
-- Name: getstudentsbybranch(integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.getstudentsbybranch(p_branch_id integer) RETURNS TABLE(out_studentid integer, out_fullname character varying, out_email character varying, out_trackname character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- 1. Check if the branch exists
    IF NOT EXISTS (
        SELECT 1 FROM Branch WHERE branchid = p_branch_id
    ) THEN
        RAISE EXCEPTION 'Branch with ID % does not exist', p_branch_id;
    END IF;

    -- 2. Return the joined result set
    RETURN QUERY
    SELECT
        s.studentid,
        s.fullname,
        s.email,
        t.trackname
    FROM Student s
    INNER JOIN Track t ON s.trackid = t.trackid
    WHERE s.branchid = p_branch_id
    ORDER BY t.trackname, s.fullname;
END;
$$;


ALTER FUNCTION public.getstudentsbybranch(p_branch_id integer) OWNER TO postgres;

--
-- TOC entry 258 (class 1255 OID 16810)
-- Name: getstudentsbytrack(integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.getstudentsbytrack(p_track_id integer) RETURNS TABLE(out_studentid integer, out_fullname character varying, out_email character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- 1. Check if the track exists
    IF NOT EXISTS (
        SELECT 1 FROM Track WHERE trackid = p_track_id
    ) THEN
        RAISE EXCEPTION 'Track with ID % does not exist', p_track_id;
    END IF;

    -- 2. Use RETURN QUERY to output the result set
    RETURN QUERY
    SELECT
        s.studentid,
        s.fullname,
        s.email
    FROM Student s
    WHERE s.trackid = p_track_id
    ORDER BY s.fullname;
END;
$$;


ALTER FUNCTION public.getstudentsbytrack(p_track_id integer) OWNER TO postgres;

--
-- TOC entry 259 (class 1255 OID 16811)
-- Name: gettrackbyid(integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.gettrackbyid(p_track_id integer) RETURNS TABLE(out_trackid integer, out_trackname character varying, out_branchid integer, out_branchname character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Track WHERE trackid = p_track_id) THEN
        RAISE EXCEPTION 'Track not found';
    END IF;

    RETURN QUERY
    SELECT t.trackid, t.trackname, b.branchid, b.branchname
    FROM Track t
    JOIN Branch b ON t.branchid = b.branchid
    WHERE t.trackid = p_track_id;
END;
$$;


ALTER FUNCTION public.gettrackbyid(p_track_id integer) OWNER TO postgres;

--
-- TOC entry 260 (class 1255 OID 16812)
-- Name: gettracksbybranch(integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.gettracksbybranch(p_branch_id integer) RETURNS TABLE(out_trackid integer, out_trackname character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Branch WHERE branchid = p_branch_id) THEN
        RAISE EXCEPTION 'Branch does not exist';
    END IF;

    RETURN QUERY
    SELECT trackid, trackname
    FROM Track
    WHERE branchid = p_branch_id
    ORDER BY trackname;
END;
$$;


ALTER FUNCTION public.gettracksbybranch(p_branch_id integer) OWNER TO postgres;

--
-- TOC entry 261 (class 1255 OID 16813)
-- Name: gettrackwithcoursecount(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.gettrackwithcoursecount() RETURNS TABLE(out_trackid integer, out_trackname character varying, out_branchname character varying, out_totalcourses bigint)
    LANGUAGE plpgsql
    AS $$
BEGIN
    RETURN QUERY
    SELECT t.trackid, t.trackname, b.branchname, COUNT(c.courseid)
    FROM Track t
    JOIN Branch b ON t.branchid = b.branchid
    LEFT JOIN Course c ON t.trackid = c.trackid
    GROUP BY t.trackid, t.trackname, b.branchname
    ORDER BY b.branchname, t.trackname;
END;
$$;


ALTER FUNCTION public.gettrackwithcoursecount() OWNER TO postgres;

--
-- TOC entry 262 (class 1255 OID 16814)
-- Name: gettrackwithstudentcount(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.gettrackwithstudentcount() RETURNS TABLE(out_trackid integer, out_trackname character varying, out_branchname character varying, out_totalstudents bigint)
    LANGUAGE plpgsql
    AS $$
BEGIN
    RETURN QUERY
    SELECT t.trackid, t.trackname, b.branchname, COUNT(s.studentid)
    FROM Track t
    JOIN Branch b ON t.branchid = b.branchid
    LEFT JOIN Student s ON t.trackid = s.trackid
    GROUP BY t.trackid, t.trackname, b.branchname
    ORDER BY b.branchname, t.trackname;
END;
$$;


ALTER FUNCTION public.gettrackwithstudentcount() OWNER TO postgres;

--
-- TOC entry 263 (class 1255 OID 16815)
-- Name: insertbranch(character varying, character varying); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.insertbranch(IN p_branch_name character varying, IN p_location character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN
 
    -- Validate name
    IF p_branch_name IS NULL OR p_branch_name = '' THEN
        RAISE EXCEPTION 'Branch name is required';
    END IF;
 
    -- Validate location
    IF p_location IS NULL OR p_location = '' THEN
        RAISE EXCEPTION 'Branch location is required';
    END IF;
 
    -- Prevent duplicate branch name
    IF EXISTS (
        SELECT 1 FROM Branch WHERE BranchName = p_branch_name
    ) THEN
        RAISE EXCEPTION 'Branch name already exists';
    END IF;
 
    -- Insert branch
    INSERT INTO Branch(BranchName, Location)
    VALUES (p_branch_name, p_location);
 
END;
$$;


ALTER PROCEDURE public.insertbranch(IN p_branch_name character varying, IN p_location character varying) OWNER TO postgres;

--
-- TOC entry 284 (class 1255 OID 16816)
-- Name: insertcourse(character varying, integer, integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.insertcourse(IN p_course_name character varying, IN p_track_id integer, IN p_instructor_id integer)
    LANGUAGE plpgsql
    AS $$
BEGIN

    -- Check empty name
    IF p_course_name IS NULL OR p_course_name = '' THEN
        RAISE EXCEPTION 'Course name is required';
    END IF;

    -- Check track exists
    IF NOT EXISTS (
        SELECT 1
        FROM Track
        WHERE TrackID = p_track_id
    ) THEN
        RAISE EXCEPTION 'Track does not exist';
    END IF;

    -- Check instructor exists
    IF NOT EXISTS (
        SELECT 1
        FROM Instructor
        WHERE InstructorID = p_instructor_id
    ) THEN
        RAISE EXCEPTION 'Instructor does not exist';
    END IF;

    -- Insert data
    INSERT INTO Course(
        CourseName,
        TrackID,
        InstructorID
    )
    VALUES(
        p_course_name,
        p_track_id,
        p_instructor_id
    );

END;
$$;


ALTER PROCEDURE public.insertcourse(IN p_course_name character varying, IN p_track_id integer, IN p_instructor_id integer) OWNER TO postgres;

--
-- TOC entry 285 (class 1255 OID 16817)
-- Name: insertinstructor(character varying, integer, character varying); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.insertinstructor(IN p_full_name character varying, IN p_department_no integer, IN p_email character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN

    -- Validation
    IF p_full_name IS NULL OR p_full_name = '' THEN
        RAISE EXCEPTION 'Instructor name is required';
    END IF;

    IF p_email IS NULL OR p_email = '' THEN
        RAISE EXCEPTION 'Email is required';
    END IF;

    -- Prevent duplicate email
    IF EXISTS (
        SELECT 1
        FROM Instructor
        WHERE Email = p_email
    ) THEN
        RAISE EXCEPTION 'Email already exists';
    END IF;

    -- Insert instructor
    INSERT INTO Instructor(
        FullName,
        DepartmentNo,
        Email
    )
    VALUES(
        p_full_name,
        p_department_no,
        p_email
    );

END;
$$;


ALTER PROCEDURE public.insertinstructor(IN p_full_name character varying, IN p_department_no integer, IN p_email character varying) OWNER TO postgres;

--
-- TOC entry 286 (class 1255 OID 16818)
-- Name: insertoption(character varying, integer, smallint); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.insertoption(IN p_option_text character varying, IN p_question_id integer, IN p_order_no smallint)
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Validate option text
    IF p_option_text IS NULL OR p_option_text = '' THEN
        RAISE EXCEPTION 'Option text is required';
    END IF;
 
    -- Check question exists
    IF NOT EXISTS (
        SELECT 1 FROM Question WHERE questionid = p_question_id
    ) THEN
        RAISE EXCEPTION 'Question does not exist';
    END IF;
 
    -- Check order number not already used for this question
    IF EXISTS (
        SELECT 1 FROM OptionTable
        WHERE questionid = p_question_id
          AND orderno    = p_order_no
    ) THEN
        RAISE EXCEPTION 'Order number % is already used for this question', p_order_no;
    END IF;
 
    -- Insert option
    INSERT INTO OptionTable(optiontext, questionid, orderno)
    VALUES (p_option_text, p_question_id, p_order_no);
END;
$$;


ALTER PROCEDURE public.insertoption(IN p_option_text character varying, IN p_question_id integer, IN p_order_no smallint) OWNER TO postgres;

--
-- TOC entry 287 (class 1255 OID 16819)
-- Name: insertquestion(character varying, character varying, integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.insertquestion(IN p_question_text character varying, IN p_type character varying, IN p_course_id integer)
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Validate question text
    IF p_question_text IS NULL OR p_question_text = '' THEN
        RAISE EXCEPTION 'Question text is required';
    END IF;
 
    -- Validate type
    IF p_type NOT IN ('MCQ', 'TF') THEN
        RAISE EXCEPTION 'Question type must be MCQ or TF';
    END IF;
 
    -- Check course exists
    IF NOT EXISTS (
        SELECT 1 FROM Course WHERE courseid = p_course_id
    ) THEN
        RAISE EXCEPTION 'Course does not exist';
    END IF;
 
    -- Insert question
    INSERT INTO Question(questiontext, type, courseid)
    VALUES (p_question_text, p_type, p_course_id);
END;
$$;


ALTER PROCEDURE public.insertquestion(IN p_question_text character varying, IN p_type character varying, IN p_course_id integer) OWNER TO postgres;

--
-- TOC entry 288 (class 1255 OID 16820)
-- Name: insertstudent(character varying, character varying, integer, integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.insertstudent(IN p_full_name character varying, IN p_email character varying, IN p_branch_id integer, IN p_track_id integer)
    LANGUAGE plpgsql
    AS $$
BEGIN
 
    -- Validate name
    IF p_full_name IS NULL OR p_full_name = '' THEN
        RAISE EXCEPTION 'Student name is required';
    END IF;
 
    -- Validate email not duplicate
    IF EXISTS (
        SELECT 1 FROM Student WHERE Email = p_email
    ) THEN
        RAISE EXCEPTION 'Email already exists';
    END IF;
 
    -- Check branch exists
    IF NOT EXISTS (
        SELECT 1 FROM Branch WHERE BranchID = p_branch_id
    ) THEN
        RAISE EXCEPTION 'Branch does not exist';
    END IF;
 
    -- Check track exists and belongs to the given branch
    IF NOT EXISTS (
        SELECT 1 FROM Track
        WHERE TrackID = p_track_id
          AND BranchID = p_branch_id
    ) THEN
        RAISE EXCEPTION 'Track does not exist or does not belong to the selected branch';
    END IF;
 
    -- Insert student
    INSERT INTO Student(FullName, Email, BranchID, TrackID)
    VALUES (p_full_name, p_email, p_branch_id, p_track_id);
 
END;
$$;


ALTER PROCEDURE public.insertstudent(IN p_full_name character varying, IN p_email character varying, IN p_branch_id integer, IN p_track_id integer) OWNER TO postgres;

--
-- TOC entry 289 (class 1255 OID 16821)
-- Name: inserttrack(character varying, integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.inserttrack(IN p_track_name character varying, IN p_branch_id integer)
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF p_track_name IS NULL OR p_track_name = '' THEN
        RAISE EXCEPTION 'Track name is required';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM Branch WHERE branchid = p_branch_id) THEN
        RAISE EXCEPTION 'Branch does not exist';
    END IF;

    IF EXISTS (SELECT 1 FROM Track WHERE trackname = p_track_name AND branchid = p_branch_id) THEN
        RAISE EXCEPTION 'Track name already exists in this branch';
    END IF;

    INSERT INTO Track(trackname, branchid)
    VALUES (p_track_name, p_branch_id);
END;
$$;


ALTER PROCEDURE public.inserttrack(IN p_track_name character varying, IN p_branch_id integer) OWNER TO postgres;

--
-- TOC entry 290 (class 1255 OID 16822)
-- Name: setmodelanswer(integer, integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.setmodelanswer(IN p_question_id integer, IN p_correct_option integer)
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Check question exists
    IF NOT EXISTS (
        SELECT 1 FROM Question WHERE questionid = p_question_id
    ) THEN
        RAISE EXCEPTION 'Question not found';
    END IF;
 
    -- Check option exists
    IF NOT EXISTS (
        SELECT 1 FROM OptionTable WHERE optionid = p_correct_option
    ) THEN
        RAISE EXCEPTION 'Option not found';
    END IF;
 
    -- Check the option belongs to this question
    IF NOT EXISTS (
        SELECT 1 FROM OptionTable
        WHERE optionid   = p_correct_option
          AND questionid = p_question_id
    ) THEN
        RAISE EXCEPTION 'This option does not belong to the given question';
    END IF;
 
    -- Insert or replace the model answer
    INSERT INTO ModelAnswer(questionid, correctoptionid)
    VALUES (p_question_id, p_correct_option)
    ON CONFLICT (questionid)
    DO UPDATE SET correctoptionid = EXCLUDED.correctoptionid;
END;
$$;


ALTER PROCEDURE public.setmodelanswer(IN p_question_id integer, IN p_correct_option integer) OWNER TO postgres;

--
-- TOC entry 292 (class 1255 OID 16823)
-- Name: sp_correctexam(integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.sp_correctexam(IN p_student_exam_id integer)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_total_grade  NUMERIC(6,2) := 0;
    v_max_points   NUMERIC(6,2) := 0;
BEGIN
    -- Check StudentExam exists
    IF NOT EXISTS (
        SELECT 1 FROM StudentExam WHERE studentexamid = p_student_exam_id
    ) THEN
        RAISE EXCEPTION 'Exam session not found';
    END IF;
 
    -- Calculate total possible points for this exam
    SELECT SUM(eq.points) INTO v_max_points
    FROM StudentExam se
    JOIN ExamQuestion eq ON se.examid = eq.examid
    WHERE se.studentexamid = p_student_exam_id;
 
    -- Calculate earned points
    SELECT SUM(eq.points) INTO v_total_grade
    FROM StudentAnswer sa
    JOIN ExamQuestion  eq ON sa.examqid       = eq.examqid
    JOIN ModelAnswer   ma ON eq.questionid    = ma.questionid
    WHERE sa.studentexamid  = p_student_exam_id
      AND sa.chosenoptionid = ma.correctoptionid;
 
    -- Handle case where student got 0 
    IF v_total_grade IS NULL THEN
        v_total_grade := 0;
    END IF;
 
    -- Write the grade and end time back to StudentExam
    UPDATE StudentExam
    SET totalgrade = v_total_grade,
        maxpoints  = v_max_points,
        endtime    = COALESCE(endtime, NOW())
    WHERE studentexamid = p_student_exam_id;
END;
$$;


ALTER PROCEDURE public.sp_correctexam(IN p_student_exam_id integer) OWNER TO postgres;

--
-- TOC entry 293 (class 1255 OID 16824)
-- Name: sp_generateexam(integer, character varying, integer, integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.sp_generateexam(IN p_course_id integer, IN p_exam_name character varying, IN p_num_mcq integer, IN p_num_tf integer)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_exam_id INT;
BEGIN

    -- Create Exam
    INSERT INTO Exam(
        ExamName,
        CourseID,
        CreatedDate
    )
    VALUES(
        p_exam_name,
        p_course_id,
        NOW()
    )
    RETURNING ExamID INTO v_exam_id;

    -- Insert MCQ Questions
    INSERT INTO ExamQuestion(
        ExamID,
        QuestionID,
        OrderNo,
        Points
    )
    SELECT
        v_exam_id,
        QuestionID,
        ROW_NUMBER() OVER(),
        1
    FROM Question
    WHERE CourseID = p_course_id
    AND Type = 'MCQ'
    ORDER BY RANDOM()
    LIMIT p_num_mcq;

    -- Insert TF Questions
    INSERT INTO ExamQuestion(
        ExamID,
        QuestionID,
        OrderNo,
        Points
    )
    SELECT
        v_exam_id,
        QuestionID,
        ROW_NUMBER() OVER(),
        1
    FROM Question
    WHERE CourseID = p_course_id
    AND Type = 'TF'
    ORDER BY RANDOM()
    LIMIT p_num_tf;

END;
$$;


ALTER PROCEDURE public.sp_generateexam(IN p_course_id integer, IN p_exam_name character varying, IN p_num_mcq integer, IN p_num_tf integer) OWNER TO postgres;

--
-- TOC entry 294 (class 1255 OID 16825)
-- Name: sp_getexamresultsforinstructor(integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.sp_getexamresultsforinstructor(p_exam_id integer) RETURNS TABLE(out_studentid integer, out_studentname character varying, out_totalgrade numeric, out_maxpoints numeric, out_scorepercent numeric, out_starttime timestamp without time zone, out_endtime timestamp without time zone)
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Check exam exists
    IF NOT EXISTS (
        SELECT 1 FROM Exam WHERE examid = p_exam_id
    ) THEN
        RAISE EXCEPTION 'Exam not found';
    END IF;
 
    RETURN QUERY
    SELECT
        s.studentid,
        s.fullname,
        se.totalgrade,
        se.maxpoints,
        ROUND((se.totalgrade / se.maxpoints) * 100, 2),
        se.starttime,
        se.endtime
    FROM StudentExam se
    JOIN Student s ON se.studentid = s.studentid
    WHERE se.examid     = p_exam_id
      AND se.totalgrade IS NOT NULL
    ORDER BY se.totalgrade DESC;
END;
$$;


ALTER FUNCTION public.sp_getexamresultsforinstructor(p_exam_id integer) OWNER TO postgres;

--
-- TOC entry 295 (class 1255 OID 16826)
-- Name: sp_getstudentanswerdetails(integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.sp_getstudentanswerdetails(p_student_exam_id integer) RETURNS TABLE(out_questionorder integer, out_questiontext character varying, out_questiontype character varying, out_studentanswer character varying, out_correctanswer character varying, out_questionpoints numeric, out_iscorrect boolean)
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Check StudentExam exists
    IF NOT EXISTS (
        SELECT 1 FROM StudentExam WHERE studentexamid = p_student_exam_id
    ) THEN
        RAISE EXCEPTION 'Exam session not found';
    END IF;
 
    RETURN QUERY
    SELECT
        eq.orderno,
        q.questiontext,
        q.type,
        chosen.optiontext,
        correct.optiontext,
        eq.points,
        CASE
            WHEN sa.chosenoptionid = ma.correctoptionid THEN TRUE
            ELSE FALSE
        END
    FROM StudentAnswer  sa
    JOIN ExamQuestion   eq      ON sa.examqid          = eq.examqid
    JOIN Question       q       ON eq.questionid       = q.questionid
    JOIN ModelAnswer    ma      ON q.questionid        = ma.questionid
    JOIN OptionTable    correct ON ma.correctoptionid  = correct.optionid
    LEFT JOIN OptionTable chosen ON sa.chosenoptionid  = chosen.optionid
    WHERE sa.studentexamid = p_student_exam_id
    ORDER BY eq.orderno;
END;
$$;


ALTER FUNCTION public.sp_getstudentanswerdetails(p_student_exam_id integer) OWNER TO postgres;

--
-- TOC entry 296 (class 1255 OID 16827)
-- Name: sp_getstudentexamresult(integer); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.sp_getstudentexamresult(p_student_exam_id integer) RETURNS TABLE(out_studentname character varying, out_examname character varying, out_starttime timestamp without time zone, out_endtime timestamp without time zone, out_totalgrade numeric, out_maxpoints numeric, out_scorepercent numeric)
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Check StudentExam exists
    IF NOT EXISTS (
        SELECT 1 FROM StudentExam WHERE studentexamid = p_student_exam_id
    ) THEN
        RAISE EXCEPTION 'Exam session not found';
    END IF;
 
    RETURN QUERY
    SELECT
        s.fullname,
        e.examname,
        se.starttime,
        se.endtime,
        se.totalgrade,
        se.maxpoints,
        ROUND((se.totalgrade / se.maxpoints) * 100, 2)
    FROM StudentExam se
    JOIN Student     s  ON se.studentid = s.studentid
    JOIN Exam        e  ON se.examid    = e.examid
    WHERE se.studentexamid = p_student_exam_id;
END;
$$;


ALTER FUNCTION public.sp_getstudentexamresult(p_student_exam_id integer) OWNER TO postgres;

--
-- TOC entry 298 (class 1255 OID 16941)
-- Name: sp_report_instructorcourses(integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.sp_report_instructorcourses(IN p_instructorid integer)
    LANGUAGE plpgsql
    AS $$
BEGIN
    SELECT
        c.CourseName,
        t.TrackName,
        COUNT(DISTINCT s.StudentID) AS StudentCount
    FROM Course c
    JOIN Track t
        ON c.TrackID = t.TrackID
    LEFT JOIN Student s
        ON s.TrackID = t.TrackID
    WHERE c.InstructorID = p_InstructorID
    GROUP BY
        c.CourseName,
        t.TrackName;
END;
$$;


ALTER PROCEDURE public.sp_report_instructorcourses(IN p_instructorid integer) OWNER TO postgres;

--
-- TOC entry 291 (class 1255 OID 16940)
-- Name: sp_report_studentgrades(integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.sp_report_studentgrades(IN p_studentid integer)
    LANGUAGE plpgsql
    AS $$
BEGIN
    SELECT
        c.CourseName,
        e.ExamName,
        se.TotalGrade,
        se.MaxPoints,
        ROUND(
            (se.TotalGrade / se.MaxPoints) * 100,
            2
        ) AS Percentage
    FROM StudentExam se
    JOIN Exam e 
        ON se.ExamID = e.ExamID
    JOIN Course c 
        ON e.CourseID = c.CourseID
    WHERE se.StudentID = p_StudentID
      AND se.TotalGrade IS NOT NULL;
END;
$$;


ALTER PROCEDURE public.sp_report_studentgrades(IN p_studentid integer) OWNER TO postgres;

--
-- TOC entry 306 (class 1255 OID 16942)
-- Name: sp_report_weakquestions(integer, double precision); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.sp_report_weakquestions(IN p_courseid integer, IN p_failthreshold double precision)
    LANGUAGE plpgsql
    AS $$
BEGIN
    SELECT
        q.QuestionID,
        q.QuestionText,
        q.CourseID,

        ROUND(
            (
                COUNT(
                    CASE
                        WHEN sa.ChosenOptionID <> ma.CorrectOptionID
                             OR sa.ChosenOptionID IS NULL
                        THEN 1
                    END
                )::NUMERIC
                /
                COUNT(sa.AnswerID)
            ) * 100,
            2
        ) AS FailureRate

    FROM Question q

    JOIN ExamQuestion eq
        ON q.QuestionID = eq.QuestionID

    JOIN StudentAnswer sa
        ON eq.ExamQID = sa.ExamQID

    JOIN ModelAnswer ma
        ON q.QuestionID = ma.QuestionID

    WHERE q.CourseID = p_CourseID

    GROUP BY
        q.QuestionID,
        q.QuestionText,
        q.CourseID

    HAVING
        (
            COUNT(
                CASE
                    WHEN sa.ChosenOptionID <> ma.CorrectOptionID
                         OR sa.ChosenOptionID IS NULL
                    THEN 1
                END
            )::FLOAT
            /
            COUNT(sa.AnswerID)
        ) > p_FailThreshold;
END;
$$;


ALTER PROCEDURE public.sp_report_weakquestions(IN p_courseid integer, IN p_failthreshold double precision) OWNER TO postgres;

--
-- TOC entry 297 (class 1255 OID 16828)
-- Name: sp_startexam(integer, integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.sp_startexam(IN p_student_id integer, IN p_exam_id integer)
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Check student exists
    IF NOT EXISTS (
        SELECT 1 FROM Student WHERE studentid = p_student_id
    ) THEN
        RAISE EXCEPTION 'Student not found';
    END IF;
 
    -- Check exam exists
    IF NOT EXISTS (
        SELECT 1 FROM Exam WHERE examid = p_exam_id
    ) THEN
        RAISE EXCEPTION 'Exam not found';
    END IF;
 
    -- Prevent duplicate attempt for the same student and exam
    IF EXISTS (
        SELECT 1 FROM StudentExam
        WHERE studentid = p_student_id
          AND examid    = p_exam_id
    ) THEN
        RAISE EXCEPTION 'Student has already started this exam';
    END IF;
 
    -- Create the exam session with start time
    INSERT INTO StudentExam(studentid, examid, starttime)
    VALUES (p_student_id, p_exam_id, NOW());
END;
$$;


ALTER PROCEDURE public.sp_startexam(IN p_student_id integer, IN p_exam_id integer) OWNER TO postgres;

--
-- TOC entry 299 (class 1255 OID 16829)
-- Name: sp_submitanswer(integer, integer, integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.sp_submitanswer(IN p_student_exam_id integer, IN p_exam_q_id integer, IN p_chosen_option_id integer)
    LANGUAGE plpgsql
    AS $$
DECLARE
    v_question_id INT;
BEGIN
    -- Check StudentExam session exists
    IF NOT EXISTS (
        SELECT 1 FROM StudentExam WHERE studentexamid = p_student_exam_id
    ) THEN
        RAISE EXCEPTION 'Exam session not found';
    END IF;
 
    -- Check ExamQuestion belongs to this exam
    IF NOT EXISTS (
        SELECT 1
        FROM StudentExam se
        JOIN ExamQuestion eq ON se.examid = eq.examid
        WHERE se.studentexamid = p_student_exam_id
          AND eq.examqid       = p_exam_q_id
    ) THEN
        RAISE EXCEPTION 'Question does not belong to this exam';
    END IF;
 
    -- Get the QuestionID for the option validation below
    SELECT questionid INTO v_question_id
    FROM ExamQuestion
    WHERE examqid = p_exam_q_id;
 
    -- Check the chosen option belongs to this question
    IF NOT EXISTS (
        SELECT 1 FROM OptionTable
        WHERE optionid   = p_chosen_option_id
          AND questionid = v_question_id
    ) THEN
        RAISE EXCEPTION 'Chosen option does not belong to this question';
    END IF;
 
    -- Insert or update the student answer
    INSERT INTO StudentAnswer(studentexamid, examqid, chosenoptionid)
    VALUES (p_student_exam_id, p_exam_q_id, p_chosen_option_id)
    ON CONFLICT (studentexamid, examqid)
    DO UPDATE SET chosenoptionid = EXCLUDED.chosenoptionid;
END;
$$;


ALTER PROCEDURE public.sp_submitanswer(IN p_student_exam_id integer, IN p_exam_q_id integer, IN p_chosen_option_id integer) OWNER TO postgres;

--
-- TOC entry 300 (class 1255 OID 16830)
-- Name: sp_submitexamanswers(integer, integer, timestamp without time zone, xml); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.sp_submitexamanswers(IN p_student_id integer, IN p_exam_id integer, IN p_end_time timestamp without time zone, IN p_answers_xml xml)
    LANGUAGE plpgsql
    AS $$
BEGIN

    -- 1. Create StudentExam
    INSERT INTO StudentExam(StudentID, ExamID, EndTime)
    VALUES (p_student_id, p_exam_id, p_end_time);

    -- 2. Insert answers from XML
    INSERT INTO StudentAnswer(StudentExamID, ExamQID, ChosenOptionID)
    SELECT
        se.StudentExamID,
        x.ExamQID,
        x.OptionID
    FROM StudentExam se,
         unnest(xpath('//Answer', p_answers_xml)) AS x;

END;
$$;


ALTER PROCEDURE public.sp_submitexamanswers(IN p_student_id integer, IN p_exam_id integer, IN p_end_time timestamp without time zone, IN p_answers_xml xml) OWNER TO postgres;

--
-- TOC entry 301 (class 1255 OID 16831)
-- Name: updatebranch(integer, character varying, character varying); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.updatebranch(IN p_branch_id integer, IN p_branch_name character varying, IN p_location character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN
 
    -- Check branch exists
    IF NOT EXISTS (
        SELECT 1 FROM Branch WHERE BranchID = p_branch_id
    ) THEN
        RAISE EXCEPTION 'Branch not found';
    END IF;
 
    -- Validate name
    IF p_branch_name IS NULL OR p_branch_name = '' THEN
        RAISE EXCEPTION 'Branch name is required';
    END IF;
 
    -- Validate location
    IF p_location IS NULL OR p_location = '' THEN
        RAISE EXCEPTION 'Branch location is required';
    END IF;
 
    -- Check name not taken by a DIFFERENT branch
    IF EXISTS (
        SELECT 1 FROM Branch
        WHERE BranchName = p_branch_name
          AND BranchID <> p_branch_id
    ) THEN
        RAISE EXCEPTION 'Branch name already used by another branch';
    END IF;
 
    -- Apply update
    UPDATE Branch
    SET BranchName = p_branch_name,
        Location   = p_location
    WHERE BranchID = p_branch_id;
 
END;
$$;


ALTER PROCEDURE public.updatebranch(IN p_branch_id integer, IN p_branch_name character varying, IN p_location character varying) OWNER TO postgres;

--
-- TOC entry 302 (class 1255 OID 16832)
-- Name: updateoption(integer, character varying); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.updateoption(IN p_option_id integer, IN p_option_text character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Check option exists
    IF NOT EXISTS (
        SELECT 1 FROM OptionTable WHERE optionid = p_option_id
    ) THEN
        RAISE EXCEPTION 'Option not found';
    END IF;
 
    -- Validate option text
    IF p_option_text IS NULL OR p_option_text = '' THEN
        RAISE EXCEPTION 'Option text is required';
    END IF;
 
    -- Apply update
    UPDATE OptionTable
    SET optiontext = p_option_text
    WHERE optionid = p_option_id;
END;
$$;


ALTER PROCEDURE public.updateoption(IN p_option_id integer, IN p_option_text character varying) OWNER TO postgres;

--
-- TOC entry 303 (class 1255 OID 16833)
-- Name: updatequestion(integer, character varying, character varying); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.updatequestion(IN p_question_id integer, IN p_question_text character varying, IN p_type character varying)
    LANGUAGE plpgsql
    AS $$
BEGIN
    -- Check question exists
    IF NOT EXISTS (
        SELECT 1 FROM Question WHERE questionid = p_question_id
    ) THEN
        RAISE EXCEPTION 'Question not found';
    END IF;
 
    -- Validate question text
    IF p_question_text IS NULL OR p_question_text = '' THEN
        RAISE EXCEPTION 'Question text is required';
    END IF;
 
    -- Validate type
    IF p_type NOT IN ('MCQ', 'TF') THEN
        RAISE EXCEPTION 'Question type must be MCQ or TF';
    END IF;
 
    -- Apply update
    UPDATE Question
    SET questiontext = p_question_text,
        type         = p_type
    WHERE questionid = p_question_id;
END;
$$;


ALTER PROCEDURE public.updatequestion(IN p_question_id integer, IN p_question_text character varying, IN p_type character varying) OWNER TO postgres;

--
-- TOC entry 304 (class 1255 OID 16834)
-- Name: updatestudent(integer, character varying, character varying, integer, integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.updatestudent(IN p_student_id integer, IN p_full_name character varying, IN p_email character varying, IN p_branch_id integer, IN p_track_id integer)
    LANGUAGE plpgsql
    AS $$
BEGIN
 
    -- Check student exists
    IF NOT EXISTS (
        SELECT 1 FROM Student WHERE StudentID = p_student_id
    ) THEN
        RAISE EXCEPTION 'Student not found';
    END IF;
 
    -- Validate name
    IF p_full_name IS NULL OR p_full_name = '' THEN
        RAISE EXCEPTION 'Student name is required';
    END IF;
 
    -- Check email not taken by a DIFFERENT student
    IF EXISTS (
        SELECT 1 FROM Student
        WHERE Email = p_email
          AND StudentID <> p_student_id
    ) THEN
        RAISE EXCEPTION 'Email already used by another student';
    END IF;
 
    -- Check branch exists
    IF NOT EXISTS (
        SELECT 1 FROM Branch WHERE BranchID = p_branch_id
    ) THEN
        RAISE EXCEPTION 'Branch does not exist';
    END IF;
 
    -- Check track belongs to branch
    IF NOT EXISTS (
        SELECT 1 FROM Track
        WHERE TrackID = p_track_id
          AND BranchID = p_branch_id
    ) THEN
        RAISE EXCEPTION 'Track does not belong to the selected branch';
    END IF;
 
    -- Apply update
    UPDATE Student
    SET FullName = p_full_name,
        Email    = p_email,
        BranchID = p_branch_id,
        TrackID  = p_track_id
    WHERE StudentID = p_student_id;
 
END;
$$;


ALTER PROCEDURE public.updatestudent(IN p_student_id integer, IN p_full_name character varying, IN p_email character varying, IN p_branch_id integer, IN p_track_id integer) OWNER TO postgres;

--
-- TOC entry 305 (class 1255 OID 16835)
-- Name: updatetrack(integer, character varying, integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.updatetrack(IN p_track_id integer, IN p_track_name character varying, IN p_branch_id integer)
    LANGUAGE plpgsql
    AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Track WHERE trackid = p_track_id) THEN
        RAISE EXCEPTION 'Track not found';
    END IF;

    IF p_track_name IS NULL OR p_track_name = '' THEN
        RAISE EXCEPTION 'Track name is required';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM Branch WHERE branchid = p_branch_id) THEN
        RAISE EXCEPTION 'Branch does not exist';
    END IF;

    IF EXISTS (SELECT 1 FROM Track WHERE trackname = p_track_name AND branchid = p_branch_id AND trackid <> p_track_id) THEN
        RAISE EXCEPTION 'Track name already used by another track in this branch';
    END IF;

    UPDATE Track
    SET trackname = p_track_name,
        branchid  = p_branch_id
    WHERE trackid = p_track_id;
END;
$$;


ALTER PROCEDURE public.updatetrack(IN p_track_id integer, IN p_track_name character varying, IN p_branch_id integer) OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- TOC entry 219 (class 1259 OID 16836)
-- Name: auditlog; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.auditlog (
    logid integer NOT NULL,
    tablename character varying(100) NOT NULL,
    operation character varying(10) NOT NULL,
    recordid integer NOT NULL,
    changedby character varying(100),
    changedat timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.auditlog OWNER TO postgres;

--
-- TOC entry 220 (class 1259 OID 16844)
-- Name: auditlog_logid_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.auditlog ALTER COLUMN logid ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.auditlog_logid_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 221 (class 1259 OID 16845)
-- Name: branch; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.branch (
    branchid integer NOT NULL,
    branchname character varying(100) NOT NULL,
    location character varying(200) NOT NULL
);


ALTER TABLE public.branch OWNER TO postgres;

--
-- TOC entry 222 (class 1259 OID 16851)
-- Name: branch_branchid_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.branch ALTER COLUMN branchid ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.branch_branchid_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 223 (class 1259 OID 16852)
-- Name: course; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.course (
    courseid integer NOT NULL,
    coursename character varying(100) NOT NULL,
    trackid integer NOT NULL,
    instructorid integer NOT NULL
);


ALTER TABLE public.course OWNER TO postgres;

--
-- TOC entry 224 (class 1259 OID 16859)
-- Name: course_courseid_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.course ALTER COLUMN courseid ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.course_courseid_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 225 (class 1259 OID 16860)
-- Name: exam; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.exam (
    examid integer NOT NULL,
    examname character varying(200) NOT NULL,
    courseid integer NOT NULL,
    createddate timestamp without time zone DEFAULT CURRENT_TIMESTAMP
);


ALTER TABLE public.exam OWNER TO postgres;

--
-- TOC entry 226 (class 1259 OID 16867)
-- Name: exam_examid_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.exam ALTER COLUMN examid ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.exam_examid_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 227 (class 1259 OID 16868)
-- Name: examquestion; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.examquestion (
    examqid integer NOT NULL,
    examid integer NOT NULL,
    questionid integer NOT NULL,
    orderno integer NOT NULL,
    points numeric(5,2) NOT NULL
);


ALTER TABLE public.examquestion OWNER TO postgres;

--
-- TOC entry 228 (class 1259 OID 16876)
-- Name: examquestion_examqid_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.examquestion ALTER COLUMN examqid ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.examquestion_examqid_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 229 (class 1259 OID 16877)
-- Name: instructor; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.instructor (
    instructorid integer NOT NULL,
    fullname character varying(150) NOT NULL,
    departmentno integer,
    email character varying(150)
);


ALTER TABLE public.instructor OWNER TO postgres;

--
-- TOC entry 230 (class 1259 OID 16882)
-- Name: instructor_instructorid_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.instructor ALTER COLUMN instructorid ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.instructor_instructorid_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 231 (class 1259 OID 16883)
-- Name: modelanswer; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.modelanswer (
    modelanswerid integer NOT NULL,
    questionid integer NOT NULL,
    correctoptionid integer NOT NULL
);


ALTER TABLE public.modelanswer OWNER TO postgres;

--
-- TOC entry 232 (class 1259 OID 16889)
-- Name: modelanswer_modelanswerid_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.modelanswer ALTER COLUMN modelanswerid ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.modelanswer_modelanswerid_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 233 (class 1259 OID 16890)
-- Name: optiontable; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.optiontable (
    optionid integer NOT NULL,
    optiontext character varying(500) NOT NULL,
    questionid integer NOT NULL,
    orderno smallint NOT NULL
);


ALTER TABLE public.optiontable OWNER TO postgres;

--
-- TOC entry 234 (class 1259 OID 16899)
-- Name: optiontable_optionid_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.optiontable ALTER COLUMN optionid ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.optiontable_optionid_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 244 (class 1259 OID 16965)
-- Name: question; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.question (
    questionid integer NOT NULL,
    questiontext text NOT NULL,
    type character varying(10),
    courseid integer,
    CONSTRAINT question_type_check CHECK (((type)::text = ANY ((ARRAY['MCQ'::character varying, 'TF'::character varying])::text[])))
);


ALTER TABLE public.question OWNER TO postgres;

--
-- TOC entry 243 (class 1259 OID 16964)
-- Name: question_questionid_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.question_questionid_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.question_questionid_seq OWNER TO postgres;

--
-- TOC entry 5167 (class 0 OID 0)
-- Dependencies: 243
-- Name: question_questionid_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.question_questionid_seq OWNED BY public.question.questionid;


--
-- TOC entry 246 (class 1259 OID 16977)
-- Name: questionoption; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.questionoption (
    optionid integer NOT NULL,
    optiontext character varying(500),
    questionid integer,
    orderno integer
);


ALTER TABLE public.questionoption OWNER TO postgres;

--
-- TOC entry 245 (class 1259 OID 16976)
-- Name: questionoption_optionid_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.questionoption_optionid_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.questionoption_optionid_seq OWNER TO postgres;

--
-- TOC entry 5168 (class 0 OID 0)
-- Dependencies: 245
-- Name: questionoption_optionid_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.questionoption_optionid_seq OWNED BY public.questionoption.optionid;


--
-- TOC entry 235 (class 1259 OID 16911)
-- Name: student; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.student (
    studentid integer NOT NULL,
    fullname character varying(150) NOT NULL,
    email character varying(150),
    branchid integer NOT NULL,
    trackid integer NOT NULL
);


ALTER TABLE public.student OWNER TO postgres;

--
-- TOC entry 236 (class 1259 OID 16918)
-- Name: student_studentid_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.student ALTER COLUMN studentid ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.student_studentid_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 237 (class 1259 OID 16919)
-- Name: studentanswer; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.studentanswer (
    answerid integer NOT NULL,
    studentexamid integer NOT NULL,
    examqid integer NOT NULL,
    chosenoptionid integer
);


ALTER TABLE public.studentanswer OWNER TO postgres;

--
-- TOC entry 238 (class 1259 OID 16925)
-- Name: studentanswer_answerid_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.studentanswer ALTER COLUMN answerid ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.studentanswer_answerid_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 239 (class 1259 OID 16926)
-- Name: studentexam; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.studentexam (
    studentexamid integer NOT NULL,
    studentid integer NOT NULL,
    examid integer NOT NULL,
    starttime timestamp without time zone,
    endtime timestamp without time zone,
    totalgrade numeric(6,2),
    maxpoints numeric(6,2)
);


ALTER TABLE public.studentexam OWNER TO postgres;

--
-- TOC entry 240 (class 1259 OID 16932)
-- Name: studentexam_studentexamid_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.studentexam ALTER COLUMN studentexamid ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.studentexam_studentexamid_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 241 (class 1259 OID 16933)
-- Name: track; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.track (
    trackid integer NOT NULL,
    trackname character varying(100) NOT NULL,
    branchid integer NOT NULL
);


ALTER TABLE public.track OWNER TO postgres;

--
-- TOC entry 242 (class 1259 OID 16939)
-- Name: track_trackid_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.track ALTER COLUMN trackid ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.track_trackid_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 4975 (class 2604 OID 16968)
-- Name: question questionid; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.question ALTER COLUMN questionid SET DEFAULT nextval('public.question_questionid_seq'::regclass);


--
-- TOC entry 4976 (class 2604 OID 16980)
-- Name: questionoption optionid; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.questionoption ALTER COLUMN optionid SET DEFAULT nextval('public.questionoption_optionid_seq'::regclass);


--
-- TOC entry 5134 (class 0 OID 16836)
-- Dependencies: 219
-- Data for Name: auditlog; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.auditlog (logid, tablename, operation, recordid, changedby, changedat) FROM stdin;
1	Question	INSERT	1	admin	2026-05-21 04:39:43.128069
2	StudentAnswer	INSERT	1	system	2026-05-21 04:39:43.128069
3	studentanswer	INSERT	7	postgres	2026-06-06 16:08:30.382476
4	studentanswer	INSERT	8	postgres	2026-06-06 16:08:30.382476
5	studentanswer	INSERT	9	postgres	2026-06-06 16:08:30.382476
6	studentanswer	INSERT	10	postgres	2026-06-06 16:08:30.382476
\.


--
-- TOC entry 5136 (class 0 OID 16845)
-- Dependencies: 221
-- Data for Name: branch; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.branch (branchid, branchname, location) FROM stdin;
13	Smart Village	Cairo
14	Alex Branch	Alexandria
\.


--
-- TOC entry 5138 (class 0 OID 16852)
-- Dependencies: 223
-- Data for Name: course; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.course (courseid, coursename, trackid, instructorid) FROM stdin;
19	SQL Server	1	1
20	PostgreSQL	2	2
21	React JS	3	3
\.


--
-- TOC entry 5140 (class 0 OID 16860)
-- Dependencies: 225
-- Data for Name: exam; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.exam (examid, examname, courseid, createddate) FROM stdin;
1	PostgreSQL Midterm	2	2026-05-21 04:39:43.128069
2	SQL Final	1	2026-05-21 04:39:43.128069
3	Mid Term Test	1	2026-06-06 16:07:42.061546
\.


--
-- TOC entry 5142 (class 0 OID 16868)
-- Dependencies: 227
-- Data for Name: examquestion; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.examquestion (examqid, examid, questionid, orderno, points) FROM stdin;
1	1	1	1	1.00
2	1	2	2	1.00
3	2	3	1	1.00
4	2	4	2	1.00
5	1	15	1	1.00
6	1	16	2	1.00
7	1	27	3	1.00
8	1	28	4	1.00
\.


--
-- TOC entry 5144 (class 0 OID 16877)
-- Dependencies: 229
-- Data for Name: instructor; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.instructor (instructorid, fullname, departmentno, email) FROM stdin;
19	Ahmed Hassan	10	ahmed@iti.gov.eg
20	Mona Ali	20	mona@iti.gov.eg
21	Omar Khaled	10	omar@iti.gov.eg
\.


--
-- TOC entry 5146 (class 0 OID 16883)
-- Dependencies: 231
-- Data for Name: modelanswer; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.modelanswer (modelanswerid, questionid, correctoptionid) FROM stdin;
1	1	1
2	2	2
3	3	1
4	4	2
\.


--
-- TOC entry 5148 (class 0 OID 16890)
-- Dependencies: 233
-- Data for Name: optiontable; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.optiontable (optionid, optiontext, questionid, orderno) FROM stdin;
\.


--
-- TOC entry 5159 (class 0 OID 16965)
-- Dependencies: 244
-- Data for Name: question; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.question (questionid, questiontext, type, courseid) FROM stdin;
13	What is PostgreSQL?	MCQ	2
14	React is a backend framework?	TF	3
15	Which command is used to select data?	MCQ	1
16	Primary Key allows duplicate values?	TF	1
25	What is PostgreSQL?	MCQ	2
26	React is a backend framework?	TF	3
27	Which command is used to select data?	MCQ	1
28	Primary Key allows duplicate values?	TF	1
\.


--
-- TOC entry 5161 (class 0 OID 16977)
-- Dependencies: 246
-- Data for Name: questionoption; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.questionoption (optionid, optiontext, questionid, orderno) FROM stdin;
29	Database	13	1
30	Programming Language	13	2
31	Operating System	13	3
32	Browser	13	4
33	True	14	1
34	False	14	2
35	SELECT	15	1
36	INSERT	15	2
37	DELETE	15	3
38	UPDATE	15	4
39	True	16	1
40	False	16	2
\.


--
-- TOC entry 5150 (class 0 OID 16911)
-- Dependencies: 235
-- Data for Name: student; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.student (studentid, fullname, email, branchid, trackid) FROM stdin;
25	Mohamed Hamdi	mohamed@gmail.com	1	1
26	Sara Adel	sara@gmail.com	1	2
27	Youssef Ali	youssef@gmail.com	2	3
28	Nada Hassan	nada@gmail.com	2	3
\.


--
-- TOC entry 5152 (class 0 OID 16919)
-- Dependencies: 237
-- Data for Name: studentanswer; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.studentanswer (answerid, studentexamid, examqid, chosenoptionid) FROM stdin;
1	1	1	1
2	1	2	2
3	2	1	2
4	2	2	2
5	3	3	1
6	3	4	2
7	1	1	2
8	1	2	3
9	1	3	4
10	1	4	1
\.


--
-- TOC entry 5154 (class 0 OID 16926)
-- Dependencies: 239
-- Data for Name: studentexam; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.studentexam (studentexamid, studentid, examid, starttime, endtime, totalgrade, maxpoints) FROM stdin;
1	1	1	2026-05-21 04:39:43.128069	2026-05-21 04:39:43.128069	2.00	2.00
2	2	1	2026-05-21 04:39:43.128069	2026-05-21 04:39:43.128069	1.00	2.00
3	1	2	2026-05-21 04:39:43.128069	2026-05-21 04:39:43.128069	2.00	2.00
4	1	1	2026-06-06 16:08:18.556606	\N	\N	\N
\.


--
-- TOC entry 5156 (class 0 OID 16933)
-- Dependencies: 241
-- Data for Name: track; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.track (trackid, trackname, branchid) FROM stdin;
19	Full Stack .NET	1
20	Python	1
21	Front-End	2
\.


--
-- TOC entry 5169 (class 0 OID 0)
-- Dependencies: 220
-- Name: auditlog_logid_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.auditlog_logid_seq', 6, true);


--
-- TOC entry 5170 (class 0 OID 0)
-- Dependencies: 222
-- Name: branch_branchid_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.branch_branchid_seq', 14, true);


--
-- TOC entry 5171 (class 0 OID 0)
-- Dependencies: 224
-- Name: course_courseid_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.course_courseid_seq', 21, true);


--
-- TOC entry 5172 (class 0 OID 0)
-- Dependencies: 226
-- Name: exam_examid_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.exam_examid_seq', 3, true);


--
-- TOC entry 5173 (class 0 OID 0)
-- Dependencies: 228
-- Name: examquestion_examqid_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.examquestion_examqid_seq', 8, true);


--
-- TOC entry 5174 (class 0 OID 0)
-- Dependencies: 230
-- Name: instructor_instructorid_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.instructor_instructorid_seq', 21, true);


--
-- TOC entry 5175 (class 0 OID 0)
-- Dependencies: 232
-- Name: modelanswer_modelanswerid_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.modelanswer_modelanswerid_seq', 4, true);


--
-- TOC entry 5176 (class 0 OID 0)
-- Dependencies: 234
-- Name: optiontable_optionid_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.optiontable_optionid_seq', 1, false);


--
-- TOC entry 5177 (class 0 OID 0)
-- Dependencies: 243
-- Name: question_questionid_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.question_questionid_seq', 28, true);


--
-- TOC entry 5178 (class 0 OID 0)
-- Dependencies: 245
-- Name: questionoption_optionid_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.questionoption_optionid_seq', 40, true);


--
-- TOC entry 5179 (class 0 OID 0)
-- Dependencies: 236
-- Name: student_studentid_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.student_studentid_seq', 28, true);


--
-- TOC entry 5180 (class 0 OID 0)
-- Dependencies: 238
-- Name: studentanswer_answerid_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.studentanswer_answerid_seq', 10, true);


--
-- TOC entry 5181 (class 0 OID 0)
-- Dependencies: 240
-- Name: studentexam_studentexamid_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.studentexam_studentexamid_seq', 4, true);


--
-- TOC entry 5182 (class 0 OID 0)
-- Dependencies: 242
-- Name: track_trackid_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.track_trackid_seq', 21, true);


--
-- TOC entry 4979 (class 2606 OID 16975)
-- Name: question question_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.question
    ADD CONSTRAINT question_pkey PRIMARY KEY (questionid);


--
-- TOC entry 4981 (class 2606 OID 16985)
-- Name: questionoption questionoption_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.questionoption
    ADD CONSTRAINT questionoption_pkey PRIMARY KEY (optionid);


--
-- TOC entry 4983 (class 2620 OID 16996)
-- Name: modelanswer trg_audit_modelanswer; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_audit_modelanswer AFTER INSERT OR DELETE OR UPDATE ON public.modelanswer FOR EACH ROW EXECUTE FUNCTION public.fn_auditlog();


--
-- TOC entry 4986 (class 2620 OID 16995)
-- Name: question trg_audit_question; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_audit_question AFTER INSERT OR DELETE OR UPDATE ON public.question FOR EACH ROW EXECUTE FUNCTION public.fn_auditlog();


--
-- TOC entry 4985 (class 2620 OID 16998)
-- Name: studentanswer trg_audit_studentanswer; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_audit_studentanswer AFTER INSERT OR DELETE OR UPDATE ON public.studentanswer FOR EACH ROW EXECUTE FUNCTION public.fn_audit_studentanswer();


--
-- TOC entry 4984 (class 2620 OID 16993)
-- Name: modelanswer trg_lockmodelanswer; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_lockmodelanswer BEFORE DELETE OR UPDATE ON public.modelanswer FOR EACH ROW EXECUTE FUNCTION public.fn_lockmodelanswer();


--
-- TOC entry 4982 (class 2606 OID 16986)
-- Name: questionoption questionoption_questionid_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.questionoption
    ADD CONSTRAINT questionoption_questionid_fkey FOREIGN KEY (questionid) REFERENCES public.question(questionid);


-- Completed on 2026-06-06 16:30:30

--
-- PostgreSQL database dump complete
--

\unrestrict 3Iy4kBm6Qwh8BgoSHUv9qEAraibeUdawdOSP5sRxrFA9hsW77vMH3A5LTWBiL0Q

