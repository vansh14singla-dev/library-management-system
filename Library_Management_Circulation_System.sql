-- Library Management & Circulation System
-- MySQL 8.0.16+
-- WARNING: This script drops and recreates the project's tables.

CREATE DATABASE IF NOT EXISTS library_management;
USE library_management;

SET FOREIGN_KEY_CHECKS=0;
DROP TABLE IF EXISTS ACQUISITION,FINE,RESERVATION,LOAN,BOOK_AUTHOR,AUTHOR,
BOOK_COPY,BOOK,SUPPLIER,CATEGORY,LIBRARIAN,MEMBER,BRANCH;
SET FOREIGN_KEY_CHECKS=1;

DROP PROCEDURE IF EXISTS sp_cursor_overdue_loans;
DROP PROCEDURE IF EXISTS sp_cursor_waiting_reservations;
DROP PROCEDURE IF EXISTS sp_issue_book;
DROP PROCEDURE IF EXISTS sp_return_book;
DROP FUNCTION IF EXISTS fn_calculate_fine;
DROP FUNCTION IF EXISTS fn_available_copies;
DROP TRIGGER IF EXISTS trg_validate_loan_before_insert;
DROP TRIGGER IF EXISTS trg_process_return_after_update;

-- PHASE 3: NORMALIZED SCHEMA (13 TABLES)

CREATE TABLE MEMBER (
 Member_ID INT AUTO_INCREMENT PRIMARY KEY,
 First_Name VARCHAR(60) NOT NULL, Last_Name VARCHAR(60) NOT NULL,
 Email VARCHAR(120) NOT NULL UNIQUE, Phone VARCHAR(20),
 Membership_Type VARCHAR(30) NOT NULL, Join_Date DATE NOT NULL,
 Status VARCHAR(20) NOT NULL DEFAULT 'Active',
 CHECK(Status IN ('Active','Suspended','Expired'))
) ENGINE=InnoDB;

CREATE TABLE BRANCH (
 Branch_ID INT AUTO_INCREMENT PRIMARY KEY,
 Branch_Name VARCHAR(100) NOT NULL, Location VARCHAR(200) NOT NULL,
 Phone VARCHAR(20)
) ENGINE=InnoDB;

CREATE TABLE LIBRARIAN (
 Librarian_ID INT AUTO_INCREMENT PRIMARY KEY,
 Name VARCHAR(120) NOT NULL, Email VARCHAR(120) NOT NULL UNIQUE,
 Role VARCHAR(50) NOT NULL, Branch_ID INT NOT NULL,
 FOREIGN KEY(Branch_ID) REFERENCES BRANCH(Branch_ID)
) ENGINE=InnoDB;

CREATE TABLE CATEGORY (
 Category_ID INT AUTO_INCREMENT PRIMARY KEY,
 Category_Name VARCHAR(100) NOT NULL UNIQUE, Description VARCHAR(255)
) ENGINE=InnoDB;

CREATE TABLE BOOK (
 Book_ID INT AUTO_INCREMENT PRIMARY KEY, ISBN VARCHAR(20) UNIQUE,
 Title VARCHAR(200) NOT NULL, Edition VARCHAR(30), Publisher VARCHAR(120),
 Publication_Year SMALLINT, Category_ID INT NOT NULL,
 CHECK(Publication_Year IS NULL OR Publication_Year BETWEEN 1450 AND 2100),
 FOREIGN KEY(Category_ID) REFERENCES CATEGORY(Category_ID)
) ENGINE=InnoDB;

CREATE TABLE BOOK_COPY (
 Copy_ID INT AUTO_INCREMENT PRIMARY KEY, Book_ID INT NOT NULL,
 Barcode VARCHAR(50) NOT NULL UNIQUE, Acquisition_Date DATE,
 Status VARCHAR(20) NOT NULL DEFAULT 'Available', Shelf_No VARCHAR(30),
 CHECK(Status IN ('Available','Issued','Lost')),
 FOREIGN KEY(Book_ID) REFERENCES BOOK(Book_ID)
) ENGINE=InnoDB;

CREATE TABLE AUTHOR (
 Author_ID INT AUTO_INCREMENT PRIMARY KEY,
 Author_Name VARCHAR(120) NOT NULL, Biography TEXT
) ENGINE=InnoDB;

CREATE TABLE BOOK_AUTHOR (
 Book_ID INT NOT NULL, Author_ID INT NOT NULL,
 Author_Order INT NOT NULL DEFAULT 1, PRIMARY KEY(Book_ID,Author_ID),
 CHECK(Author_Order>=1),
 FOREIGN KEY(Book_ID) REFERENCES BOOK(Book_ID),
 FOREIGN KEY(Author_ID) REFERENCES AUTHOR(Author_ID)
) ENGINE=InnoDB;

CREATE TABLE LOAN (
 Loan_ID INT AUTO_INCREMENT PRIMARY KEY, Member_ID INT NOT NULL,
 Copy_ID INT NOT NULL, Librarian_ID INT NOT NULL,
 Issue_Date DATE NOT NULL, Due_Date DATE NOT NULL, Return_Date DATE,
 Renewal_Count INT NOT NULL DEFAULT 0,
 Status VARCHAR(20) NOT NULL DEFAULT 'Active',
 CHECK(Due_Date>=Issue_Date),
 CHECK(Return_Date IS NULL OR Return_Date>=Issue_Date),
 CHECK(Renewal_Count>=0), CHECK(Status IN ('Active','Returned','Overdue')),
 FOREIGN KEY(Member_ID) REFERENCES MEMBER(Member_ID),
 FOREIGN KEY(Copy_ID) REFERENCES BOOK_COPY(Copy_ID),
 FOREIGN KEY(Librarian_ID) REFERENCES LIBRARIAN(Librarian_ID)
) ENGINE=InnoDB;

CREATE TABLE RESERVATION (
 Reservation_ID INT AUTO_INCREMENT PRIMARY KEY, Member_ID INT NOT NULL,
 Book_ID INT NOT NULL, Request_Date DATE NOT NULL, Queue_Position INT,
 Status VARCHAR(20) NOT NULL DEFAULT 'Waiting',
 CHECK(Queue_Position IS NULL OR Queue_Position>=1),
 CHECK(Status IN ('Waiting','Fulfilled','Cancelled')),
 FOREIGN KEY(Member_ID) REFERENCES MEMBER(Member_ID),
 FOREIGN KEY(Book_ID) REFERENCES BOOK(Book_ID)
) ENGINE=InnoDB;

CREATE TABLE FINE (
 Fine_ID INT AUTO_INCREMENT PRIMARY KEY, Loan_ID INT NOT NULL UNIQUE,
 Amount DECIMAL(10,2) NOT NULL, Reason VARCHAR(255) NOT NULL,
 Paid_Date DATE, Status VARCHAR(20) NOT NULL DEFAULT 'Unpaid',
 CHECK(Amount>=0), CHECK(Status IN ('Unpaid','Paid','Waived')),
 FOREIGN KEY(Loan_ID) REFERENCES LOAN(Loan_ID)
) ENGINE=InnoDB;

CREATE TABLE SUPPLIER (
 Supplier_ID INT AUTO_INCREMENT PRIMARY KEY,
 Supplier_Name VARCHAR(150) NOT NULL, Phone VARCHAR(20),
 Email VARCHAR(120) UNIQUE, Address VARCHAR(255)
) ENGINE=InnoDB;

CREATE TABLE ACQUISITION (
 Acquisition_ID INT AUTO_INCREMENT PRIMARY KEY, Supplier_ID INT NOT NULL,
 Branch_ID INT NOT NULL, Book_ID INT NOT NULL, Order_Date DATE NOT NULL,
 Quantity INT NOT NULL, Unit_Cost DECIMAL(10,2) NOT NULL, Received_Date DATE,
 CHECK(Quantity>0), CHECK(Unit_Cost>=0),
 CHECK(Received_Date IS NULL OR Received_Date>=Order_Date),
 FOREIGN KEY(Supplier_ID) REFERENCES SUPPLIER(Supplier_ID),
 FOREIGN KEY(Branch_ID) REFERENCES BRANCH(Branch_ID),
 FOREIGN KEY(Book_ID) REFERENCES BOOK(Book_ID)
) ENGINE=InnoDB;

-- SAMPLE DATA
INSERT INTO BRANCH VALUES
(1,'Central Library','Rajpura Campus','01762-200001'),
(2,'North Wing Library','North Academic Block','01762-200002');

INSERT INTO MEMBER VALUES
(1,'Aarav','Sharma','aarav.sharma@example.com','9876500001','Student','2026-01-10','Active'),
(2,'Meera','Kapoor','meera.kapoor@example.com','9876500002','Faculty','2026-02-05','Active');

INSERT INTO CATEGORY VALUES
(1,'Computer Science','Computing and programming books'),
(2,'Mathematics','Mathematics and statistics books');

INSERT INTO SUPPLIER VALUES
(1,'Academic Book House','9810000001','sales@academicbooks.example','Sector 17, Chandigarh');

INSERT INTO AUTHOR VALUES
(1,'Robert C. Martin','Author of software engineering books'),
(2,'Thomas H. Cormen','Computer science author and educator');

INSERT INTO LIBRARIAN VALUES
(1,'Neha Verma','neha.verma@library.example','Head Librarian',1),
(2,'Rohan Mehta','rohan.mehta@library.example','Assistant Librarian',2);

INSERT INTO BOOK VALUES
(1,'9780132350884','Clean Code','1st','Prentice Hall',2008,1),
(2,'9780262033848','Introduction to Algorithms','3rd','MIT Press',2009,1),
(3,'9780120000001','Applied Statistics','2nd','Academic Press',2022,2);

INSERT INTO BOOK_COPY VALUES
(1,1,'BC-0001','2026-01-15','Available','CS-A1'),
(2,1,'BC-0002','2026-01-15','Issued','CS-A1'),
(3,2,'BC-0003','2026-02-10','Available','CS-A2');

INSERT INTO BOOK_AUTHOR VALUES(1,1,1),(2,2,1);

INSERT INTO LOAN VALUES
(1,2,2,1,'2026-11-01','2026-11-15',NULL,0,'Active'),
(2,1,3,2,'2026-10-01','2026-10-10','2026-10-12',1,'Returned');

INSERT INTO RESERVATION VALUES
(1,1,1,'2026-11-02',1,'Waiting'),
(2,2,2,'2026-11-03',1,'Fulfilled');

-- Correct fine: two overdue days x Rs. 10/day.
INSERT INTO FINE VALUES(1,2,20.00,'Late return','2026-10-13','Paid');

INSERT INTO ACQUISITION VALUES
(1,1,1,3,'2026-10-20',5,450.00,'2026-10-28');

-- PHASE 4: FUNCTIONS, TRIGGERS AND STORED PROGRAMS
DELIMITER $$

CREATE FUNCTION fn_calculate_fine(p_due_date DATE,p_return_date DATE)
RETURNS DECIMAL(10,2)
DETERMINISTIC
NO SQL
BEGIN
 DECLARE v_days INT DEFAULT 0;
 IF p_due_date IS NULL OR p_return_date IS NULL THEN RETURN 0.00; END IF;
 SET v_days=GREATEST(DATEDIFF(p_return_date,p_due_date),0);
 RETURN v_days*10.00;
END$$

CREATE FUNCTION fn_available_copies(p_book_id INT)
RETURNS INT
READS SQL DATA
BEGIN
 DECLARE v_count INT DEFAULT 0;
 DECLARE v_exists INT DEFAULT 0;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION RETURN -1;
 IF p_book_id IS NULL THEN RETURN -1; END IF;
 SELECT COUNT(*) INTO v_exists FROM BOOK WHERE Book_ID=p_book_id;
 IF v_exists=0 THEN RETURN -1; END IF;
 SELECT COUNT(*) INTO v_count FROM BOOK_COPY
 WHERE Book_ID=p_book_id AND Status='Available';
 RETURN v_count;
END$$

CREATE TRIGGER trg_validate_loan_before_insert
BEFORE INSERT ON LOAN FOR EACH ROW
BEGIN
 DECLARE v_member_status VARCHAR(20);
 DECLARE v_copy_status VARCHAR(20);
 DECLARE v_member_count INT DEFAULT 0;
 DECLARE v_copy_count INT DEFAULT 0;
 DECLARE v_active_loans INT DEFAULT 0;

 SELECT COUNT(*) INTO v_member_count FROM MEMBER WHERE Member_ID=NEW.Member_ID;
 IF v_member_count=0 THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Cannot issue book: member does not exist';
 END IF;
 SELECT Status INTO v_member_status FROM MEMBER WHERE Member_ID=NEW.Member_ID;
 IF v_member_status<>'Active' THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Cannot issue book: member is not Active';
 END IF;

 SELECT COUNT(*) INTO v_copy_count FROM BOOK_COPY WHERE Copy_ID=NEW.Copy_ID;
 IF v_copy_count=0 THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Cannot issue book: copy does not exist';
 END IF;
 SELECT Status INTO v_copy_status FROM BOOK_COPY WHERE Copy_ID=NEW.Copy_ID;
 IF v_copy_status<>'Available' THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Cannot issue book: copy is not Available';
 END IF;

 SELECT COUNT(*) INTO v_active_loans FROM LOAN
 WHERE Copy_ID=NEW.Copy_ID AND Status IN('Active','Overdue') AND Return_Date IS NULL;
 IF v_active_loans>0 THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Cannot issue book: copy already has an active loan';
 END IF;

 IF NEW.Issue_Date IS NULL OR NEW.Due_Date IS NULL OR NEW.Due_Date<NEW.Issue_Date THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Cannot issue book: invalid issue or due date';
 END IF;
END$$

CREATE TRIGGER trg_process_return_after_update
AFTER UPDATE ON LOAN FOR EACH ROW
BEGIN
 DECLARE v_fine DECIMAL(10,2) DEFAULT 0.00;
 IF NEW.Status='Returned' AND OLD.Status<>'Returned' THEN
  IF NEW.Return_Date IS NULL THEN
   SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Return failed: Return_Date is required';
  END IF;
  IF NEW.Return_Date<OLD.Issue_Date THEN
   SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Return failed: Return_Date is before Issue_Date';
  END IF;

  UPDATE BOOK_COPY SET Status='Available' WHERE Copy_ID=NEW.Copy_ID;
  SET v_fine=fn_calculate_fine(NEW.Due_Date,NEW.Return_Date);
  IF v_fine>0.00 THEN
   INSERT INTO FINE(Loan_ID,Amount,Reason,Paid_Date,Status)
   VALUES(NEW.Loan_ID,v_fine,'Late return',NULL,'Unpaid')
   ON DUPLICATE KEY UPDATE Amount=VALUES(Amount),
    Reason=VALUES(Reason),Status='Unpaid';
  END IF;
 END IF;
END$$

CREATE PROCEDURE sp_issue_book(
 IN p_member_id INT, IN p_copy_id INT, IN p_librarian_id INT,
 IN p_due_date DATE, OUT p_loan_id INT, OUT p_message VARCHAR(200)
)
BEGIN
 DECLARE v_member_status VARCHAR(20);
 DECLARE v_copy_status VARCHAR(20);
 DECLARE v_err_msg TEXT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION
 BEGIN
  GET DIAGNOSTICS CONDITION 1 v_err_msg=MESSAGE_TEXT;
  ROLLBACK; SET p_loan_id=NULL;
  SET p_message=CONCAT('Error: ',v_err_msg);
 END;

 SET p_loan_id=NULL; SET p_message='';
 START TRANSACTION;

 SELECT Status INTO v_member_status FROM MEMBER
 WHERE Member_ID=p_member_id FOR UPDATE;
 IF v_member_status IS NULL THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Issue failed: member does not exist';
 END IF;
 IF v_member_status<>'Active' THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Issue failed: member is not Active';
 END IF;

 SELECT Status INTO v_copy_status FROM BOOK_COPY
 WHERE Copy_ID=p_copy_id FOR UPDATE;
 IF v_copy_status IS NULL THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Issue failed: copy does not exist';
 END IF;
 IF v_copy_status<>'Available' THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Issue failed: copy is not Available';
 END IF;
 IF p_due_date IS NULL OR p_due_date<CURDATE() THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Issue failed: invalid due date';
 END IF;

 INSERT INTO LOAN(Member_ID,Copy_ID,Librarian_ID,Issue_Date,Due_Date,
  Return_Date,Renewal_Count,Status)
 VALUES(p_member_id,p_copy_id,p_librarian_id,CURDATE(),p_due_date,NULL,0,'Active');
 SET p_loan_id=LAST_INSERT_ID();
 UPDATE BOOK_COPY SET Status='Issued' WHERE Copy_ID=p_copy_id;
 COMMIT;
 SET p_message='Book issued successfully';
END$$

CREATE PROCEDURE sp_return_book(
 IN p_loan_id INT, IN p_return_date DATE,
 OUT p_fine_amount DECIMAL(10,2), OUT p_message VARCHAR(200)
)
BEGIN
 DECLARE v_status VARCHAR(20);
 DECLARE v_issue_date DATE;
 DECLARE v_due_date DATE;
 DECLARE v_err_msg TEXT;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION
 BEGIN
  GET DIAGNOSTICS CONDITION 1 v_err_msg=MESSAGE_TEXT;
  ROLLBACK; SET p_fine_amount=NULL;
  SET p_message=CONCAT('Error: ',v_err_msg);
 END;

 SET p_fine_amount=0.00; SET p_message='';
 START TRANSACTION;
 SELECT Status,Issue_Date,Due_Date INTO v_status,v_issue_date,v_due_date
 FROM LOAN WHERE Loan_ID=p_loan_id FOR UPDATE;

 IF v_status IS NULL THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Return failed: loan does not exist';
 END IF;
 IF v_status='Returned' THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Return failed: loan is already returned';
 END IF;
 IF p_return_date IS NULL OR p_return_date<v_issue_date THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Return failed: invalid return date';
 END IF;

 UPDATE LOAN SET Return_Date=p_return_date,Status='Returned'
 WHERE Loan_ID=p_loan_id;
 SET p_fine_amount=fn_calculate_fine(v_due_date,p_return_date);
 SET p_message='Book returned successfully';
 COMMIT;
END$$

CREATE PROCEDURE sp_cursor_overdue_loans(
 OUT p_overdue_count DECIMAL(10,0), OUT p_total_expected_fine DECIMAL(10,2)
)
BEGIN
 DECLARE v_done INT DEFAULT 0;
 DECLARE v_loan_id INT;
 DECLARE v_member_name VARCHAR(130);
 DECLARE v_title VARCHAR(200);
 DECLARE v_due_date DATE;
 DECLARE v_days_overdue INT;
 DECLARE v_fine DECIMAL(10,2) DEFAULT 0.00;

 DECLARE cur_overdue CURSOR FOR
  SELECT L.Loan_ID,CONCAT(M.First_Name,' ',M.Last_Name),B.Title,
   L.Due_Date,DATEDIFF(CURDATE(),L.Due_Date)
  FROM LOAN L JOIN MEMBER M ON M.Member_ID=L.Member_ID
  JOIN BOOK_COPY BC ON BC.Copy_ID=L.Copy_ID
  JOIN BOOK B ON B.Book_ID=BC.Book_ID
  WHERE L.Return_Date IS NULL AND L.Status IN('Active','Overdue')
   AND L.Due_Date<CURDATE() ORDER BY L.Due_Date;
 DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done=1;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION
 BEGIN
  DROP TEMPORARY TABLE IF EXISTS tmp_overdue_loans;
  SET p_overdue_count=NULL; SET p_total_expected_fine=NULL;
  RESIGNAL;
 END;

 SET p_overdue_count=0; SET p_total_expected_fine=0.00;
 DROP TEMPORARY TABLE IF EXISTS tmp_overdue_loans;
 CREATE TEMPORARY TABLE tmp_overdue_loans(
  Loan_ID INT,Member_Name VARCHAR(130),Book_Title VARCHAR(200),
  Due_Date DATE,Days_Overdue INT,Expected_Fine DECIMAL(10,2)
 );
 OPEN cur_overdue;
 read_loop: LOOP
  FETCH cur_overdue INTO v_loan_id,v_member_name,v_title,v_due_date,v_days_overdue;
  IF v_done=1 THEN LEAVE read_loop; END IF;
  SET v_fine=fn_calculate_fine(v_due_date,CURDATE());
  INSERT INTO tmp_overdue_loans VALUES
   (v_loan_id,v_member_name,v_title,v_due_date,v_days_overdue,v_fine);
  SET p_overdue_count=p_overdue_count+1;
  SET p_total_expected_fine=p_total_expected_fine+v_fine;
 END LOOP;
 CLOSE cur_overdue;
 SELECT * FROM tmp_overdue_loans ORDER BY Due_Date;
 DROP TEMPORARY TABLE tmp_overdue_loans;
END$$

CREATE PROCEDURE sp_cursor_waiting_reservations(
 IN p_book_id INT, OUT p_waiting_count INT
)
BEGIN
 DECLARE v_done INT DEFAULT 0;
 DECLARE v_rank INT DEFAULT 0;
 DECLARE v_book_exists INT DEFAULT 0;
 DECLARE v_reservation_id INT;
 DECLARE v_member_id INT;
 DECLARE v_member_name VARCHAR(130);
 DECLARE v_queue_position INT;
 DECLARE v_request_date DATE;
 DECLARE v_days_waiting INT;
 DECLARE v_note VARCHAR(30);

 DECLARE cur_waiting CURSOR FOR
  SELECT R.Reservation_ID,R.Member_ID,CONCAT(M.First_Name,' ',M.Last_Name),
   R.Queue_Position,R.Request_Date
  FROM RESERVATION R JOIN MEMBER M ON M.Member_ID=R.Member_ID
  WHERE R.Book_ID=p_book_id AND R.Status='Waiting'
  ORDER BY R.Queue_Position,R.Request_Date,R.Reservation_ID;
 DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done=1;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION
 BEGIN
  DROP TEMPORARY TABLE IF EXISTS tmp_waiting_reservations;
  SET p_waiting_count=NULL; RESIGNAL;
 END;

 SET p_waiting_count=0;
 SELECT COUNT(*) INTO v_book_exists FROM BOOK WHERE Book_ID=p_book_id;
 IF v_book_exists=0 THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Report failed: Book_ID does not exist';
 END IF;

 DROP TEMPORARY TABLE IF EXISTS tmp_waiting_reservations;
 CREATE TEMPORARY TABLE tmp_waiting_reservations(
  Reservation_ID INT,Member_ID INT,Member_Name VARCHAR(130),
  Queue_Position INT,Request_Date DATE,Days_Waiting INT,Queue_Note VARCHAR(30)
 );
 OPEN cur_waiting;
 read_loop: LOOP
  FETCH cur_waiting INTO v_reservation_id,v_member_id,v_member_name,
   v_queue_position,v_request_date;
  IF v_done=1 THEN LEAVE read_loop; END IF;
  SET v_rank=v_rank+1;
  SET v_days_waiting=DATEDIFF(CURDATE(),v_request_date);
  IF v_rank=1 THEN SET v_note='Next in line';
  ELSE SET v_note='Waiting'; END IF;
  INSERT INTO tmp_waiting_reservations VALUES
   (v_reservation_id,v_member_id,v_member_name,v_queue_position,
    v_request_date,v_days_waiting,v_note);
 END LOOP;
 CLOSE cur_waiting;
 SET p_waiting_count=v_rank;
 SELECT * FROM tmp_waiting_reservations ORDER BY Queue_Position,Request_Date;
 DROP TEMPORARY TABLE tmp_waiting_reservations;
END$$

DELIMITER ;

-- BASIC VERIFICATION
SHOW TABLES;
SELECT B.Book_ID,B.Title,C.Category_Name
FROM BOOK B JOIN CATEGORY C ON B.Category_ID=C.Category_ID;

SELECT L.Loan_ID,M.First_Name,M.Last_Name,B.Title,BC.Barcode,
 LIB.Name AS Processed_By,L.Issue_Date,L.Due_Date,L.Status
FROM LOAN L JOIN MEMBER M ON L.Member_ID=M.Member_ID
JOIN BOOK_COPY BC ON L.Copy_ID=BC.Copy_ID
JOIN BOOK B ON BC.Book_ID=B.Book_ID
JOIN LIBRARIAN LIB ON L.Librarian_ID=LIB.Librarian_ID;

SELECT fn_calculate_fine('2026-11-10','2026-11-13') AS Three_Day_Fine;
SELECT fn_available_copies(1) AS Available_Copies;
SELECT fn_available_copies(9999) AS Invalid_Book;

-- Cursor examples
CALL sp_cursor_overdue_loans(@overdue_count,@total_fine);
SELECT @overdue_count AS Overdue_Loans,@total_fine AS Total_Expected_Fine;
CALL sp_cursor_waiting_reservations(1,@waiting_count);
SELECT @waiting_count AS Waiting_Members;

-- Procedure examples (uncomment and run separately):
-- CALL sp_issue_book(1,1,1,DATE_ADD(CURDATE(),INTERVAL 14 DAY),@loan_id,@msg);
-- SELECT @loan_id AS New_Loan_ID,@msg AS Message;
-- CALL sp_return_book(@loan_id,CURDATE(),@fine,@msg);
-- SELECT @fine AS Fine_Amount,@msg AS Message;
