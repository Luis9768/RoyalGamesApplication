-- =========================================================
-- Script de Criação e População do Banco Royal_Gamess (SSMS)
-- Compatível com SQL Server / SQL Server Express / LocalDB
-- =========================================================

IF DB_ID('Royal_Gamess') IS NULL
BEGIN
    CREATE DATABASE Royal_Gamess;
END
GO

USE Royal_Gamess;
GO

-- =========================================
-- TABELA: Usuario
-- =========================================
IF OBJECT_ID('dbo.Usuario', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Usuario
    (
        UsuarioId INT IDENTITY(1,1) PRIMARY KEY,
        Nome NVARCHAR(60) NOT NULL,
        Email VARCHAR(70) NOT NULL UNIQUE,
        Senha VARBINARY(32) NOT NULL,
        StatusUsuario BIT DEFAULT 1
    );
END
GO

-- =========================================
-- TABELA: Plataforma
-- =========================================
IF OBJECT_ID('dbo.Plataforma', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Plataforma
    (
        PlataformaId INT IDENTITY(1,1) PRIMARY KEY,
        Nome VARCHAR(50) NOT NULL
    );
END
GO

-- =========================================
-- TABELA: Promocao
-- =========================================
IF OBJECT_ID('dbo.Promocao', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Promocao
    (
        PromocaoId INT IDENTITY(1,1) PRIMARY KEY,
        Nome VARCHAR(50) NOT NULL,
        DataExpiração DATETIME2(0) NOT NULL,
        StatusPromocao BIT NOT NULL DEFAULT 1
    );
END
GO

-- =========================================
-- TABELA: Genero
-- =========================================
IF OBJECT_ID('dbo.Genero', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Genero
    (
        GeneroId INT IDENTITY(1,1) PRIMARY KEY,
        Nome VARCHAR(50) NOT NULL
    );
END
GO

-- =========================================
-- TABELA: ClassificacaoIndicativa
-- =========================================
IF OBJECT_ID('dbo.ClassificacaoIndicativa', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.ClassificacaoIndicativa
    (
        ClassificacaoIndicativaId INT IDENTITY(1,1) PRIMARY KEY,
        Classificacao VARCHAR(50) NOT NULL
    );
END
GO

-- =========================================
-- TABELA: Jogo
-- =========================================
IF OBJECT_ID('dbo.Jogo', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Jogo
    (
        JogoId INT IDENTITY(1,1) PRIMARY KEY,
        Nome VARCHAR(150),
        Descricao NVARCHAR(255),
        Preco DECIMAL(10,2),
        StatusJogo BIT DEFAULT 1,
        Imagem VARBINARY(MAX) NOT NULL,
        UsuarioIdFK INT FOREIGN KEY REFERENCES dbo.Usuario(UsuarioId),
        ClassificaçãoIdFK INT FOREIGN KEY REFERENCES dbo.ClassificacaoIndicativa(ClassificacaoIndicativaId)
    );
END
GO

-- =========================================
-- TABELA: Log_Alteracao_Jogo
-- =========================================
IF OBJECT_ID('dbo.Log_Alteracao_Jogo', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Log_Alteracao_Jogo
    (
        Log_Alteracao_Jogo_Id INT IDENTITY(1,1) PRIMARY KEY,
        DataAlteracao DATETIME2(0) NOT NULL,
        NomeAnterior VARCHAR(150) NOT NULL,
        PrecoAnterior DECIMAL(10,2) NOT NULL,
        JogoId INT FOREIGN KEY REFERENCES dbo.Jogo(JogoId)
    );
END
GO

-- =========================================
-- TABELA: JogoPlataforma
-- =========================================
IF OBJECT_ID('dbo.JogoPlataforma', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.JogoPlataforma
    (
        PlataformaIdFK INT NOT NULL,
        JogoIdFK INT NOT NULL,

        CONSTRAINT Jogo_Plataforma_Id_FK
            PRIMARY KEY (PlataformaIdFK, JogoIdFK),

        CONSTRAINT FK_JogoPlataforma_Plataforma
            FOREIGN KEY (PlataformaIdFK)
            REFERENCES dbo.Plataforma(PlataformaId)
            ON DELETE CASCADE,

        CONSTRAINT FK_JogoPlataforma_Jogo
            FOREIGN KEY (JogoIdFK)
            REFERENCES dbo.Jogo(JogoId)
            ON DELETE CASCADE
    );
END
GO

-- =========================================
-- TABELA: JogoGenero
-- =========================================
IF OBJECT_ID('dbo.JogoGenero', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.JogoGenero
    (
        JogoIdFK INT NOT NULL,
        GeneroIdFK INT NOT NULL,

        CONSTRAINT Jogo_Genero_Id_FK
            PRIMARY KEY (JogoIdFK, GeneroIdFK),

        CONSTRAINT FK_JogoGenero_Jogo
            FOREIGN KEY (JogoIdFK)
            REFERENCES dbo.Jogo(JogoId)
            ON DELETE CASCADE,

        CONSTRAINT FK_JogoGenero_Genero
            FOREIGN KEY (GeneroIdFK)
            REFERENCES dbo.Genero(GeneroId)
            ON DELETE CASCADE
    );
END
GO

-- =========================================
-- TABELA: JogoPromocao
-- =========================================
IF OBJECT_ID('dbo.JogoPromocao', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.JogoPromocao
    (
        JogoIdFK INT NOT NULL,
        PromocaoIdFK INT NOT NULL,
        PrecoAtual DECIMAL(10,2) NOT NULL,

        CONSTRAINT Jogo_Promocao_Id_FK
            PRIMARY KEY (JogoIdFK, PromocaoIdFK),

        CONSTRAINT FK_JogoPromocao_Jogo
            FOREIGN KEY (JogoIdFK)
            REFERENCES dbo.Jogo(JogoId)
            ON DELETE CASCADE,

        CONSTRAINT FK_JogoPromocao_Promocao
            FOREIGN KEY (PromocaoIdFK)
            REFERENCES dbo.Promocao(PromocaoId)
            ON DELETE CASCADE
    );
END
GO

-- =========================================
-- TRIGGER: EXCLUSÃO LÓGICA DE JOGO
-- =========================================
CREATE OR ALTER TRIGGER dbo.trg_excluirJogo
ON dbo.Jogo
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE game
    SET StatusJogo = 0
    FROM dbo.Jogo game
    INNER JOIN deleted d
        ON d.JogoId = game.JogoId;
END
GO

-- =========================================
-- TRIGGER: EXCLUSÃO LÓGICA DE USUÁRIO
-- =========================================
CREATE OR ALTER TRIGGER dbo.trg_ExclusaoUsuario
ON dbo.Usuario
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE usr
    SET StatusUsuario = 0
    FROM dbo.Usuario usr
    INNER JOIN deleted d
        ON d.UsuarioId = usr.UsuarioId;
END
GO

-- =========================================
-- TRIGGER: LOG DE ALTERAÇÃO DE JOGO
-- =========================================
CREATE OR ALTER TRIGGER dbo.trg_AlteracaoJogo
ON dbo.Jogo
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.Log_Alteracao_Jogo
    (
        DataAlteracao,
        JogoId,
        NomeAnterior,
        PrecoAnterior
    )
    SELECT
        GETDATE(),
        d.JogoId,
        ISNULL(d.Nome, ''),
        ISNULL(d.Preco, 0)
    FROM deleted d
    INNER JOIN inserted i ON i.JogoId = d.JogoId
    WHERE ISNULL(d.Nome, '') <> ISNULL(i.Nome, '')
       OR ISNULL(d.Preco, 0) <> ISNULL(i.Preco, 0);
END
GO

-- =========================================
-- DADOS INICIAIS (SEED)
-- =========================================

-- Usuário Admin (email: carlos@vhburguer.com | senha: admin@123)
IF NOT EXISTS (SELECT 1 FROM dbo.Usuario WHERE Email = 'carlos@vhburguer.com')
BEGIN
    INSERT INTO dbo.Usuario (Nome, Email, Senha, StatusUsuario)
    VALUES (
        'Carlos Lima (Admin)',
        'carlos@vhburguer.com',
        HASHBYTES('SHA2_256', 'admin@123'),
        1
    );
END
GO

-- Plataformas
IF NOT EXISTS (SELECT 1 FROM dbo.Plataforma)
BEGIN
    INSERT INTO dbo.Plataforma (Nome) VALUES
        ('PC'),
        ('PlayStation 4'),
        ('PlayStation 5'),
        ('Xbox One'),
        ('Xbox Series X/S'),
        ('Nintendo Switch');
END
GO

-- Gêneros
IF NOT EXISTS (SELECT 1 FROM dbo.Genero)
BEGIN
    INSERT INTO dbo.Genero (Nome) VALUES
        ('Terror'),
        ('Sandbox'),
        ('FPS'),
        ('Hack and Slash'),
        ('Soulslike'),
        ('RPG'),
        ('Ação'),
        ('Aventura');
END
GO

-- Classificações Indicativas
IF NOT EXISTS (SELECT 1 FROM dbo.ClassificacaoIndicativa)
BEGIN
    INSERT INTO dbo.ClassificacaoIndicativa (Classificacao) VALUES
        ('Livre'),
        ('10 anos'),
        ('12 anos'),
        ('14 anos'),
        ('16 anos'),
        ('18 anos');
END
GO
