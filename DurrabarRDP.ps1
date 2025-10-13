# Lista de computadores onde vai derrubar sessões
$Computers = @("D-IN-BAR-LOG-02")

# Lista de usuários que devem ser derrubados (nomes conforme aparecem no quser)
$Users = @("admrn")

# Modo teste (DryRun = apenas listar, sem derrubar)
$DryRun = $false

Write-Host "Iniciando derrubada de sessões RDP..." -ForegroundColor Cyan

foreach ($c in $Computers) {
    Write-Host "`nConectando em $c ..." -ForegroundColor Yellow
    try {
        $raw = Invoke-Command -ComputerName $c -ScriptBlock { quser 2>&1 } -ErrorAction Stop

        if (-not $raw) {
            Write-Host "  Nenhuma sessão encontrada." -ForegroundColor DarkYellow
            continue
        }

        # Remove cabeçalho do quser
        $lines = $raw -split "`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ -and ($_ -notmatch 'USERNAME') }

        foreach ($line in $lines) {
            $parts = $line -split '\s+'
            if ($parts.Count -lt 3) { continue }

            $username = $parts[0]
            $id = $parts[2]

            if ($Users -contains $username) {
                Write-Host "  Encontrado: $username  ID:$id  -> $line" -ForegroundColor Green
                if ($DryRun) {
                    Write-Host "    [DRYRUN] Não será feito logoff." -ForegroundColor Gray
                } else {
                    try {
                        Invoke-Command -ComputerName $c -ScriptBlock { param($s) logoff $s 2>&1 } -ArgumentList $id -ErrorAction Stop
                        Write-Host "    Logoff executado para $username (ID $id)." -ForegroundColor Cyan
                    } catch {
                        Write-Host "    Erro ao dar logoff ID $id em $c: $($_.Exception.Message)" -ForegroundColor Red
                    }
                }
            }
        }

    } catch {
        Write-Host "  Erro conectando em $c: $($_.Exception.Message)" -ForegroundColor Red
    }
}

Write-Host "`nConcluído." -ForegroundColor Cyan
