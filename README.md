# Xiaomi Sound Outdoor Monitor — v1.1

Monitor independente e gratuito para a caixa Bluetooth Xiaomi Sound Outdoor no Windows.

![Painel principal](docs/monitor.png)

*Captura da versão de desenvolvimento que deu origem à v1.0.0.*

## Recursos

- Bateria reportada pelo Windows, indicador circular e histórico gráfico.
- Estado da conexão Bluetooth e contador de desconexões por sessão.
- Volume e formato de mixagem WASAPI, perfis Bluetooth e informações PnP.
- Diagnóstico sob demanda e exportação de relatório TXT.
- Ícone na bandeja, alerta de bateria baixa e intervalo configurável.
- Código PowerShell e C# embutido, sem instalador ou dependências externas adicionais em um Windows compatível.

## Requisitos e execução

Windows 10/11 x64, Windows PowerShell 5.1, módulo PnpDevice e .NET Framework com Windows Forms. Testado no Windows 10; Windows 11 ainda não validado. Uma caixa Xiaomi Sound Outdoor emparelhada por vez.

1. Baixe o ZIP da release ou use **Code > Download ZIP** no GitHub.
2. Extraia em uma pasta gravável.
3. Conecte a caixa via Bluetooth.
4. Abra o PowerShell na pasta extraída e execute `.\Gerar-Launcher.ps1`.
5. Abra `XiaomiMonitor-GUI.exe` para iniciar sem console. Mantenha o executável e o script na mesma pasta.

O launcher é compilado localmente pelo .NET Framework do Windows. Como alternativa, `Iniciar.cmd` continua disponível e pode exibir o terminal. Consulte [INSTALACAO.md](INSTALACAO.md) para mais detalhes.

Se a política do Windows impedir a execução, revise o código e a origem do arquivo e respeite as políticas do computador. Não é necessário desativar proteções globalmente.

## Atualização da v1.1

Feche a versão anterior antes de substituir os arquivos. Preserve `bateria.csv` e `ajustes.json` para manter histórico e preferências. A v1.1 inclui launcher gráfico, ícone próprio e correção da restauração pela bandeja.

## Uso e limitações

Minimize para a bandeja; clique duas vezes para restaurar ou use o menu de contexto para sair. Fechar a janela encerra o monitor. A opção de abrir minimizado vale para a próxima abertura manual.

Ajustes são gravados em `ajustes.json`. Por padrão, consultas a cada 5 segundos e alerta em 20%. O tempo de consulta é adicional ao intervalo, portanto volume e bateria não são instantâneos. As notificações dependem do Windows.

O gráfico utiliza até 2.000 amostras de `bateria.csv`, registradas a cada minuto ou mudança de carga com conexão confirmada. A linha pode unir sessões separadas. A autonomia é uma projeção linear que requer 30 minutos de observação e queda de 10 pontos na sessão atual; não é uma medição direta. Recarga ou interrupção longa reinicia a estimativa.

O volume é o da saída estéreo do Windows; o formato WASAPI não representa o codec Bluetooth. Perfis detectados podem estar inativos. O nível de bateria depende dos dados disponibilizados pelo dispositivo e pelo Windows.

## Privacidade

O código não contém serviço de telemetria ou envio de relatórios pela internet. Histórico e ajustes são locais. Relatórios e diagnósticos podem conter identificadores de hardware e endereços Bluetooth: revise antes de publicar. Não envie seus CSVs ou configurações pessoais ao repositório.

## Contribuições e licença

Sugestões, relatos de problemas e pull requests são bem-vindos. Informe a versão do Windows e descreva como reproduzir o problema, sem divulgar identificadores pessoais.

Licença MIT. Projeto comunitário independente, sem afiliação ou endosso da Xiaomi. Não inclui firmware nem aplicativo oficial da fabricante.

Desenvolvido por **KuKomidus & KomiKus**, com auxílio do ChatGPT.
