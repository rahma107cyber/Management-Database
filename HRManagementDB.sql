/*
    Human Resources (HR) Management Database
    SQL Server (T-SQL)
    Fictional sample data for learning and portfolio use.
*/
IF DB_ID(N'HRManagementDB') IS NULL
    CREATE DATABASE HRManagementDB;
GO
USE HRManagementDB;
GO

DROP TABLE IF EXISTS LeaveRequests;
DROP TABLE IF EXISTS Payroll;
DROP TABLE IF EXISTS Attendance;
DROP TABLE IF EXISTS Employees;
DROP TABLE IF EXISTS Departments;
GO

CREATE TABLE Departments (
    DepartmentID INT IDENTITY(1,1) PRIMARY KEY,
    DepartmentName NVARCHAR(80) NOT NULL UNIQUE,
    Location NVARCHAR(80) NULL
);

CREATE TABLE Employees (
    EmployeeID INT IDENTITY(1,1) PRIMARY KEY,
    DepartmentID INT NOT NULL,
    FullName NVARCHAR(100) NOT NULL,
    JobTitle NVARCHAR(80) NOT NULL,
    Email NVARCHAR(120) NOT NULL UNIQUE,
    Phone NVARCHAR(20) NULL,
    HireDate DATE NOT NULL,
    EmploymentStatus NVARCHAR(20) NOT NULL DEFAULT 'Active'
        CHECK (EmploymentStatus IN ('Active','On Leave','Resigned')),
    CONSTRAINT FK_Employees_Departments FOREIGN KEY (DepartmentID)
        REFERENCES Departments(DepartmentID)
);

CREATE TABLE Attendance (
    AttendanceID INT IDENTITY(1,1) PRIMARY KEY,
    EmployeeID INT NOT NULL,
    AttendanceDate DATE NOT NULL,
    CheckInTime TIME NULL,
    CheckOutTime TIME NULL,
    AttendanceStatus NVARCHAR(20) NOT NULL
        CHECK (AttendanceStatus IN ('Present','Absent','Late','Leave')),
    CONSTRAINT FK_Attendance_Employees FOREIGN KEY (EmployeeID)
        REFERENCES Employees(EmployeeID),
    CONSTRAINT UQ_Attendance_Employee_Date UNIQUE (EmployeeID, AttendanceDate),
    CONSTRAINT CK_Attendance_Times CHECK (
        CheckOutTime IS NULL OR CheckInTime IS NULL OR CheckOutTime >= CheckInTime
    )
);

CREATE TABLE Payroll (
    PayrollID INT IDENTITY(1,1) PRIMARY KEY,
    EmployeeID INT NOT NULL,
    PayPeriod DATE NOT NULL,
    BasicSalary DECIMAL(10,2) NOT NULL CHECK (BasicSalary >= 0),
    Allowances DECIMAL(10,2) NOT NULL DEFAULT 0 CHECK (Allowances >= 0),
    Deductions DECIMAL(10,2) NOT NULL DEFAULT 0 CHECK (Deductions >= 0),
    PaymentDate DATE NULL,
    PaymentStatus NVARCHAR(20) NOT NULL DEFAULT 'Pending'
        CHECK (PaymentStatus IN ('Pending','Paid')),
    CONSTRAINT FK_Payroll_Employees FOREIGN KEY (EmployeeID)
        REFERENCES Employees(EmployeeID),
    CONSTRAINT UQ_Payroll_Employee_Period UNIQUE (EmployeeID, PayPeriod)
);

CREATE TABLE LeaveRequests (
    LeaveRequestID INT IDENTITY(1,1) PRIMARY KEY,
    EmployeeID INT NOT NULL,
    LeaveType NVARCHAR(40) NOT NULL,
    StartDate DATE NOT NULL,
    EndDate DATE NOT NULL,
    RequestStatus NVARCHAR(20) NOT NULL DEFAULT 'Pending'
        CHECK (RequestStatus IN ('Pending','Approved','Rejected')),
    RequestDate DATE NOT NULL DEFAULT CAST(GETDATE() AS DATE),
    CONSTRAINT FK_LeaveRequests_Employees FOREIGN KEY (EmployeeID)
        REFERENCES Employees(EmployeeID),
    CONSTRAINT CK_LeaveRequests_Dates CHECK (EndDate >= StartDate)
);
GO

INSERT INTO Departments (DepartmentName, Location) VALUES
(N'Information Technology',N'Floor 2'),
(N'Human Resources',N'Floor 1'),
(N'Finance',N'Floor 3'),
(N'Sales',N'Floor 1');

INSERT INTO Employees
(DepartmentID, FullName, JobTitle, Email, Phone, HireDate, EmploymentStatus) VALUES
(1,N'Ahmed Samir',N'Software Developer',N'ahmed.hr@example.com',N'01050000001','2022-03-15','Active'),
(2,N'Mona Adel',N'HR Specialist',N'mona.hr@example.com',N'01050000002','2021-07-01','Active'),
(3,N'Omar Hany',N'Accountant',N'omar.hr@example.com',N'01050000003','2023-01-10','Active'),
(4,N'Sara Nabil',N'Sales Representative',N'sara.hr@example.com',N'01050000004','2024-05-20','On Leave'),
(1,N'Youssef Ali',N'IT Support Specialist',N'youssef.hr@example.com',N'01050000005','2020-11-02','Active');

INSERT INTO Attendance
(EmployeeID, AttendanceDate, CheckInTime, CheckOutTime, AttendanceStatus) VALUES
(1,'2026-12-01','08:55','17:00','Present'),
(2,'2026-12-01','09:20','17:05','Late'),
(3,'2026-12-01','09:00','17:00','Present'),
(5,'2026-12-01','08:50','16:55','Present'),
(1,'2026-12-02','09:05','17:10','Late'),
(2,'2026-12-02',NULL,NULL,'Absent');

INSERT INTO Payroll
(EmployeeID, PayPeriod, BasicSalary, Allowances, Deductions, PaymentDate, PaymentStatus) VALUES
(1,'2026-11-01',18000.00,1500.00,500.00,'2026-11-30','Paid'),
(2,'2026-11-01',14000.00,1000.00,250.00,'2026-11-30','Paid'),
(3,'2026-11-01',12500.00,800.00,300.00,'2026-11-30','Paid'),
(4,'2026-11-01',11000.00,500.00,0.00,NULL,'Pending'),
(5,'2026-11-01',13500.00,700.00,200.00,'2026-11-30','Paid');

INSERT INTO LeaveRequests
(EmployeeID, LeaveType, StartDate, EndDate, RequestStatus, RequestDate) VALUES
(1,N'Annual Leave','2026-12-20','2026-12-24','Approved','2026-11-25'),
(2,N'Sick Leave','2026-12-03','2026-12-04','Approved','2026-12-02'),
(4,N'Annual Leave','2026-12-10','2026-12-15','Pending','2026-12-01');
GO

-- 1. List employees with department names.
SELECT e.EmployeeID, e.FullName, e.JobTitle, d.DepartmentName,
       e.HireDate, e.EmploymentStatus
FROM Employees AS e
JOIN Departments AS d ON d.DepartmentID = e.DepartmentID
ORDER BY d.DepartmentName, e.FullName;

-- 2. Calculate net salary for each payroll record.
SELECT e.FullName, p.PayPeriod, p.BasicSalary, p.Allowances,
       p.Deductions,
       p.BasicSalary + p.Allowances - p.Deductions AS NetSalary,
       p.PaymentStatus
FROM Payroll AS p
JOIN Employees AS e ON e.EmployeeID = p.EmployeeID
ORDER BY e.FullName;

-- 3. Attendance summary by employee.
SELECT e.FullName,
       COUNT(*) AS RecordedDays,
       SUM(CASE WHEN a.AttendanceStatus = 'Present' THEN 1 ELSE 0 END) AS PresentDays,
       SUM(CASE WHEN a.AttendanceStatus = 'Late' THEN 1 ELSE 0 END) AS LateDays,
       SUM(CASE WHEN a.AttendanceStatus = 'Absent' THEN 1 ELSE 0 END) AS AbsentDays
FROM Attendance AS a
JOIN Employees AS e ON e.EmployeeID = a.EmployeeID
GROUP BY e.EmployeeID, e.FullName
ORDER BY e.FullName;

-- 4. Show leave requests with employee names.
SELECT e.FullName, lr.LeaveType, lr.StartDate, lr.EndDate,
       lr.RequestStatus
FROM LeaveRequests AS lr
JOIN Employees AS e ON e.EmployeeID = lr.EmployeeID
ORDER BY lr.RequestDate DESC;

-- 5. Count employees in each department.
SELECT d.DepartmentName, COUNT(e.EmployeeID) AS EmployeeCount
FROM Departments AS d
LEFT JOIN Employees AS e ON e.DepartmentID = d.DepartmentID
GROUP BY d.DepartmentID, d.DepartmentName
ORDER BY d.DepartmentName;

-- 6. Total net payroll by department for each pay period.
SELECT d.DepartmentName, p.PayPeriod,
       SUM(p.BasicSalary + p.Allowances - p.Deductions) AS TotalNetPayroll
FROM Payroll AS p
JOIN Employees AS e ON e.EmployeeID = p.EmployeeID
JOIN Departments AS d ON d.DepartmentID = e.DepartmentID
GROUP BY d.DepartmentName, p.PayPeriod
ORDER BY p.PayPeriod, d.DepartmentName;
GO
