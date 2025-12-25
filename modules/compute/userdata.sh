#!/bin/bash
set -e

# Update system
echo "Updating system packages..."
yum update -y

# Install Nginx
echo "Installing Nginx..."
amazon-linux-extras install -y nginx1

# Start and enable Nginx
systemctl start nginx
systemctl enable nginx

# Create a simple test page
INSTANCE_ID=$(ec2-metadata --instance-id | cut -d " " -f 2)
AZ=$(ec2-metadata --availability-zone | cut -d " " -f 2)
PRIVATE_IP=$(ec2-metadata --local-ipv4 | cut -d " " -f 2)

cat > /usr/share/nginx/html/index.html <<EOF
<!DOCTYPE html>
<html>
<head>
    <title>Nginx Test Server</title>
    <style>
        body { 
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; 
            margin: 0;
            padding: 0;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            min-height: 100vh;
            display: flex;
            align-items: center;
            justify-content: center;
        }
        .container { 
            background: white; 
            padding: 40px; 
            border-radius: 12px; 
            box-shadow: 0 10px 40px rgba(0,0,0,0.2);
            max-width: 600px;
            width: 90%;
        }
        h1 { 
            color: #667eea; 
            margin: 0 0 20px 0;
            font-size: 2em;
        }
        .status {
            background: #d4edda;
            color: #155724;
            padding: 15px;
            border-radius: 8px;
            margin: 20px 0;
            border-left: 4px solid #28a745;
        }
        .info { 
            margin: 15px 0; 
            padding: 15px; 
            background: #f8f9fa; 
            border-left: 4px solid #667eea;
            border-radius: 4px;
        }
        .info-row {
            display: flex;
            justify-content: space-between;
            margin: 8px 0;
        }
        .label {
            font-weight: 600;
            color: #495057;
        }
        .value {
            color: #6c757d;
            font-family: 'Courier New', monospace;
        }
        .footer {
            margin-top: 20px;
            padding-top: 20px;
            border-top: 1px solid #dee2e6;
            color: #6c757d;
            font-size: 0.9em;
            text-align: center;
        }
    </style>
</head>
<body>
    <div class="container">
        <h1>🚀 Nginx Server Running</h1>
        
        <div class="status">
            <strong>✓ Server Status:</strong> Operational
        </div>
        
        <div class="info">
            <div class="info-row">
                <span class="label">Instance ID:</span>
                <span class="value">$INSTANCE_ID</span>
            </div>
            <div class="info-row">
                <span class="label">Availability Zone:</span>
                <span class="value">$AZ</span>
            </div>
            <div class="info-row">
                <span class="label">Private IP:</span>
                <span class="value">$PRIVATE_IP</span>
            </div>
            <div class="info-row">
                <span class="label">Hostname:</span>
                <span class="value">$(hostname -f)</span>
            </div>
        </div>
        
        <div class="footer">
            <p>Powered by Amazon Linux 2 + Nginx</p>
            <p>Use AWS Session Manager to connect for database testing</p>
        </div>
    </div>
</body>
</html>
EOF

# Set proper permissions
chmod 644 /usr/share/nginx/html/index.html

echo "✓ Nginx installation and configuration completed successfully!"