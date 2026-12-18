<?php
header("Content-Type: application/json; charset=UTF-8");
session_start();

$host = "localhost";
$user = "root";
$pass = "";
$dbname = "atlas_db";

$conn = new mysqli($host, $user, $pass, $dbname);
if ($conn->connect_error) {
    http_response_code(500);
    echo json_encode(["status" => "error", "message" => "Database connection failed"]);
    exit;
}
$conn->set_charset("utf8mb4");
?>