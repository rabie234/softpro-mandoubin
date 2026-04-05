<?php
session_start();
ini_set('display_errors', 1);
ini_set('display_startup_errors', 1);
error_reporting(E_ALL);

$servername = "50.87.144.160";
$username = "softprom_Admin";
$password = "mhD2p@ss";
$dbname = "softprom_WEBPOS_TEST";

$conn = new mysqli($servername, $username, $password, $dbname);
header('Content-Type: application/json');

if ($conn->connect_error) {
    die(json_encode(['status' => 'error', 'message' => "فشل الاتصال بقاعدة البيانات: " . $conn->connect_error]));
}

if ($_SERVER["REQUEST_METHOD"] == "POST") {
    $json = file_get_contents("php://input");
    $data = json_decode($json, true);

    // if (json_last_error() === JSON_ERROR_NONE && isset($data['invoices'])) {
        foreach ($data['invoices'] as $invoice) {
            
            $result = $conn->query("SELECT MAX(IdOp) AS last_id FROM invoice WHERE idwhouse=18");
            $row = $result->fetch_assoc();
            $nextIdOp = $row['last_id'] ? $row['last_id'] + 1 : 1;

           

            // Insert invoice header
            $stmt = $conn->prepare("INSERT INTO invoice (IdOp, iddealer, DocDate, VATAmnt, TotAmnt, NetAmnt, CashAmount, Perc, Discount, Ref, idwhouse, UserID, SyncOffline, typedoc) 
                VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)");

            $stmt->bind_param("iisddddddsiiii",
                $nextIdOp,
                $invoice['iddealer'],
                $invoice['DocDate'],
                $invoice['VATAmnt'],
                $invoice['TotAmnt'],
                $invoice['NetAmnt'],
                $invoice['CashAmount'],
                $invoice['Perc'],
                $invoice['Discount'],
                $invoice['Ref'],
                $invoice['idwhouse'],
                $invoice['UserID'],
                $invoice['SyncOffline'],
                $invoice['typedoc']
            );

            if (!$stmt->execute()) {
                echo json_encode(['status' => 'error', 'message' => 'فشل في إدخال الفاتورة: ' . $stmt->error]);
                exit;
            }

            // Insert items for this invoice
            if (isset($invoice['items']) && is_array($invoice['items'])) {
                foreach ($invoice['items'] as $item) {
                    if (!isset($item['IdItem'])) continue;

                    $result = $conn->query("SELECT MAX(IdRec) AS last_id FROM invoicedetails");
                    $row = $result->fetch_assoc();
                    $nextIdRec = $row['last_id'] ? $row['last_id'] + 1 : 1;

                    $stmtItem = $conn->prepare("INSERT INTO invoicedetails (IdRec, IdOp, IdWh, IdItem, Description, NbInUnit, IdUnit, qty, Price, discount, Perc, VATLine, Nett, Cost, Purchase, LastCost, Notes)
                        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)");

                    $stmtItem->bind_param("iiiisidididddddds",
                        $nextIdRec,
                        $nextIdOp,
                        $item['idWh'],
                        $item['IdItem'],
                        $item['Description'],
                        $item['NbInUnit'],
                        $item['IdUnit'],
                        $item['qty'],
                        $item['Price'],
                        $item['discount'],
                        $item['Perc'],
                        $item['VATLine'],
                        $item['Nett'],
                        $item['Cost'],
                        $item['Purchase'],
                        $item['LastCost'],
                        $item['Notes']
                    );

                    if (!$stmtItem->execute()) {
                        echo json_encode(['status' => 'error', 'message' => 'فشل في إدخال تفاصيل الفاتورة: ' . $stmtItem->error]);
                        exit;
                    }
                }
            }
        }

        echo json_encode([
            'status' => 'success',
            'message' => 'تم حفظ الفاتورة بنجاح'
        ]);
    // } else {
    //     echo json_encode([
    //         'status' => 'error',
    //         'message' => 'بيانات JSON غير صالحة أو غير موجودة'
    //     ]);
    // }
} else {
    echo json_encode([
        'status' => 'error',
        'message' => "الطلب غير صالح"
    ]);
}
?>
