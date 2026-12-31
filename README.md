# 와우 포에버 설정 옮기기 (윈도우)

1. 게임을 끕니다.
2. **[install.bat 받기](https://github.com/sangchane/wow-forever-setup/releases/download/setup/install.bat)**
3. 받은 파일을 두 번 누르고 비밀번호를 넣습니다.
4. 「됐습니다」가 나오면 게임을 켭니다.

브라우저가 파일을 막으면 「유지」, 윈도우가 막으면 「추가 정보」와 「실행」을 차례로 누릅니다.
그래도 막히면 `윈도우 키 + R` 을 누르고 아래 줄을 붙여 넣습니다.

```
powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://raw.githubusercontent.com/sangchane/wow-forever-setup/main/install.ps1 | iex; pause"
```

원래 있던 애드온과 설정은 `_forever_` 폴더 안의 `before-날짜` 폴더에 남습니다.
묶음은 비밀번호로 잠겨 있습니다. 개인용입니다.
