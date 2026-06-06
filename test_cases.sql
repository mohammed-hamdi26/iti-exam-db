SELECT * FROM Branch;
SELECT * FROM Track;
SELECT * FROM Course;
SELECT * FROM Question LIMIT 5;

-- tests 
INSERT INTO Exam (ExamName, CourseID)
VALUES ('Mid Term Test', 1)
RETURNING ExamID;

INSERT INTO ExamQuestion (ExamID, QuestionID, OrderNo, Points)
SELECT 
    1,
    QuestionID,
    ROW_NUMBER() OVER (ORDER BY QuestionID),
    1
FROM Question
WHERE CourseID = 1
LIMIT 15;


INSERT INTO StudentExam (StudentID, ExamID, StartTime)
VALUES (1, 1, NOW())
RETURNING StudentExamID;

INSERT INTO StudentAnswer (StudentExamID, ExamQID, ChosenOptionID)
VALUES 
(1, 1, 2),
(1, 2, 3),
(1, 3, 4),
(1, 4, 1);


SELECT 
    c.CourseName,
    se.TotalGrade,
    se.MaxPoints,
    (se.TotalGrade / se.MaxPoints) * 100 AS Percentage
FROM StudentExam se
JOIN Exam e ON se.ExamID = e.ExamID
JOIN Course c ON e.CourseID = c.CourseID
WHERE se.StudentID = 1;


SELECT * FROM Exam;
SELECT * FROM ExamQuestion;
SELECT * FROM StudentExam;
SELECT * FROM StudentAnswer;