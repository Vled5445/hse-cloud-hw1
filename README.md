# HSE Cloud Computing · ДЗ №1

[Скачать демонстрацию экрана, MP4 · 3:28](https://github.com/Vled5445/hse-cloud-hw1/raw/refs/heads/main/demo.mp4) · [Открыть файл на GitHub](demo.mp4)

## Что проверено

- Профиль yc привязан к учебному каталогу. В кадре показаны только идентификаторы облака, каталога и зона.
- Для ручного стенда созданы VPC, подсеть и прерываемая Ubuntu 24.04 LTS. Подключение через `ssh yc-hw1`.
- code-server работает через systemd и слушает 127.0.0.1:8080. После перезагрузки сервис активен, SHA-256 файла demo.txt сохранилась.
- Terraform разворачивает отдельную сеть, подсеть, группу безопасности и ВМ. В конце записи показано удаление всех четырёх ресурсов.

## Повторный запуск

1. Установить yc и Terraform. Пример настроек зеркала провайдера — terraform.rc.example.
2. Скопировать terraform.tfvars.example в terraform.tfvars. Указать учебные идентификаторы, путь к открытому ключу и доверенный IPv4 с маской /32. Передать YC_TOKEN через окружение.
3. Выполнить `terraform init`, `terraform validate`, `terraform plan -out=demo.tfplan`. После проверки плана выполнить `terraform apply demo.tfplan`.
4. Узнать адрес через `terraform output -raw public_ipv4`. В ~/.ssh/config настроить алиас для новой машины.

```sshconfig
Host yc-hw1
    HostName <PUBLIC_IP>
    User ubuntu
    IdentityFile ~/.ssh/id_ed25519
    IdentitiesOnly yes
    LocalForward 127.0.0.1:8080 127.0.0.1:8080
```

5. Подключиться по SSH, дождаться `sudo cloud-init status --wait`. Открыть http://127.0.0.1:8080 в браузере и авторизоваться вне записи. После `sudo reboot` заново подключиться и проверить файл.
6. Выполнить `terraform destroy`. Ручный стенд удаляется отдельно.
