# Xiaomi Sound Outdoor Monitor — v1.1

Monitor independente para Windows, desenvolvido por KuKomidus & KomiKus.
Não afiliado à Xiaomi.

## Requisitos

- Windows 10/11 x64, Windows PowerShell 5.1 e .NET Framework.
- Xiaomi Sound Outdoor emparelhada e conectada por Bluetooth.
- Uma pasta gravável para os arquivos do monitor.

## Iniciar sem console

1. Extraia todos os arquivos em uma única pasta.
2. Abra o PowerShell nessa pasta e execute:

   ```powershell
   .\Gerar-Launcher.ps1
   ```

3. Abra **XiaomiMonitor-GUI.exe**. Mantenha o executável e o arquivo
   XiaomiMonitor.ps1 na mesma pasta.

O launcher é compilado localmente pelo compilador .NET Framework do Windows,
sem instalar módulos adicionais. O monitor mantém suas rotinas em PowerShell
e utiliza a política RemoteSigned, sem alteração da política global.
Se houver bloqueio de scripts baixados, revise a origem e respeite as regras
do computador. Não é necessário desabilitar proteções.

Como alternativa, Iniciar.cmd continua disponível e pode exibir o terminal.

## Bandeja

- Minimizar oculta a janela e mantém a leitura de bateria em segundo plano.
- Dois cliques no ícone de bateria restauram a janela.
- O menu do ícone contém as ações de abrir e sair.
- Fechar a janela encerra o monitor.

## Atualização

Feche a versão anterior antes de substituir os arquivos do programa.
Preserve bateria.csv e ajustes.json para manter histórico e preferências.
Não publique esses arquivos nem relatórios de diagnóstico: são dados locais.

## Mudanças da v1.1

- Launcher gráfico com ícone próprio, sem janela de console.
- Correção da minimização e da restauração pela bandeja.
- Preservação da coleta, histórico, autonomia estimada e recursos de diagnóstico.
- Identificação pública padronizada como 1.1.

Base funcional: versão interna 6.2, testada pelo mantenedor.
A versão pública altera somente os rótulos de identificação da versão.
