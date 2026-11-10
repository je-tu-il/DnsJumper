FROM mcr.microsoft.com/powershell:latest
WORKDIR /app
COPY . .
CMD ["pwsh", "-Command", "Write-Host 'DnsJumper targets Windows netsh/DnsClient'"]
