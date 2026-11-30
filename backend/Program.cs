using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;
using Microsoft.OpenApi.Models;
using RoyalGamess.Aplications.Autenticacao;
using RoyalGamess.Aplications.Services;
using RoyalGamess.Contexts;
using RoyalGamess.Interfaces;
using RoyalGamess.Repositorys;
using System.Globalization;
using System.Text;

CultureInfo.DefaultThreadCurrentCulture = CultureInfo.InvariantCulture;
CultureInfo.DefaultThreadCurrentUICulture = CultureInfo.InvariantCulture;

var builder = WebApplication.CreateBuilder(args);

// Add services to the container.

builder.Services.AddControllers();
// Learn more about configuring Swagger/OpenAPI at https://aka.ms/aspnetcore/swashbuckle
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();

builder.Services.AddSwaggerGen(c =>
{
    c.AddSecurityDefinition("Bearer", new OpenApiSecurityScheme
    {
        Name = "Authorization",
        Type = SecuritySchemeType.Http,
        Scheme = "bearer",
        BearerFormat = "JWT",
        In = ParameterLocation.Header,
        Description = "Value: Bearer TokenJWT"
    });
    c.AddSecurityRequirement(new OpenApiSecurityRequirement
    {
        {
            new OpenApiSecurityScheme
            {
                Reference = new OpenApiReference
                {
                    Type = ReferenceType.SecurityScheme,
                    Id = "Bearer"
                }
            },
            new string[] {}
        }
    });
});

// Configuração de conexão SQL Server (com suporte a ConnectionStrings:Default e DATABASE_URL)
string connectionString = builder.Configuration.GetConnectionString("Default")
                          ?? Environment.GetEnvironmentVariable("DATABASE_URL")
                          ?? builder.Configuration["DATABASE_URL"]
                          ?? "Server=localhost;Database=Royal_Gamess;Trusted_Connection=True;TrustServerCertificate=True;";

builder.Services.AddDbContext<Royal_GamesssContext>(options =>
{
    options.UseSqlServer(connectionString);
});

// Usurio
builder.Services.AddScoped<IUsuarioRepository, UsuarioRepository>();
builder.Services.AddScoped<UsuarioService>();
//AutenticaoJwt
builder.Services.AddScoped<AutenticacaoService>();
builder.Services.AddScoped<GeradorTokenJWT>();
// Genero
builder.Services.AddScoped<IGeneroRepository, GeneroRepository>();
builder.Services.AddScoped<GeneroService>();

// Classifica��o Indicativa
builder.Services.AddScoped<IClassificacaoIndicativa, ClassificacaoIndicativaRepository>();
builder.Services.AddScoped<ClassificacaoService>();

builder.Services.AddScoped<IJogoRepository, JogoRepository>();
builder.Services.AddScoped<JogoService>();

builder.Services.AddScoped<ILogAlteracaoJogoRepository, LogAlteracaoJogoRepository>();
builder.Services.AddScoped<LogAlteracaoJogoService>();

//promocao
builder.Services.AddScoped<IPromocaoRepository, PromocaoRepository>();
builder.Services.AddScoped<PromocaoService>();

//plataforma
builder.Services.AddScoped<IPlataformaRepository, PlataformaRepository>();
builder.Services.AddScoped<PlataformaService>();

builder.Services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
     .AddJwtBearer(options =>
     {
         // L� a chave secreta definida no appsettings.json.
         // Essa chave � usada para ASSINAR o token quando ele � gerado
         // e tamb�m para VALIDAR se o token recebido � verdadeiro.
         var chave = builder.Configuration["Jwt:Key"]!;

         // Quem emitiu o token (ex: nome da sua aplica��o).
         // Serve para evitar aceitar tokens de outro sistema.
         var issuer = builder.Configuration["Jwt:Issuer"]!;

         // Para quem o token foi criado (normalmente o frontend ou a pr�pria API).
         // Tamb�m ajuda a garantir que o token pertence ao seu sistema.
         var audience = builder.Configuration["Jwt:Audience"]!;

         // Define as regras que ser�o usadas para validar o token recebido.
         options.TokenValidationParameters = new TokenValidationParameters
         {
             // Verifica se o emissor do token � v�lido
             // (se bate com o issuer configurado).
             ValidateIssuer = true,

             // Verifica se o destinat�rio do token � v�lido
             // (se bate com o audience configurado).
             ValidateAudience = true,

             // Verifica se o token ainda est� dentro do prazo de validade.
             // Se j� expirou, a requisi��o ser� negada.
             ValidateLifetime = true,

             // Verifica se a assinatura do token � v�lida.
             // Isso garante que o token n�o foi alterado.
             ValidateIssuerSigningKey = true,

             // Define qual emissor � considerado v�lido.
             ValidIssuer = issuer,

             // Define qual audience � considerado v�lido.
             ValidAudience = audience,

             // Define qual chave ser� usada para validar a assinatura do token.
             // A mesma chave usada na gera��o do JWT deve estar aqui.
             IssuerSigningKey = new SymmetricSecurityKey(
                 Encoding.UTF8.GetBytes(chave)
             )
         };
     });



builder.Services.AddCors(options =>
{
    options.AddPolicy("AllowAll", policy =>
    {
        policy.AllowAnyOrigin()
              .AllowAnyHeader()
              .AllowAnyMethod();
    });
});


var app = builder.Build();      

// Inicialização automática do schema e seed do banco SQL Server (com retry para aguardar container subir)
using (var scope = app.Services.CreateScope())
{
    var logger = scope.ServiceProvider.GetRequiredService<ILogger<Program>>();
    var context = scope.ServiceProvider.GetRequiredService<Royal_GamesssContext>();

    const int maxTentativas = 5;
    for (int tentativa = 1; tentativa <= maxTentativas; tentativa++)
    {
        try
        {
            RoyalGamess.Aplications.Data.DbInitializer.Initialize(context);
            break;
        }
        catch (Exception ex)
        {
            logger.LogWarning(ex, "Tentativa {Tentativa}/{Max} ao inicializar/conectar com o SQL Server.", tentativa, maxTentativas);
            if (tentativa == maxTentativas)
            {
                logger.LogError(ex, "Erro ao inicializar/conectar com o SQL Server após {Max} tentativas.", maxTentativas);
            }
            else
            {
                Thread.Sleep(3000);
            }
        }
    }
}

// Swagger habilitado para testes locais e em deploy
app.UseSwagger();
app.UseSwaggerUI(c =>
{
    c.SwaggerEndpoint("/swagger/v1/swagger.json", "Royal Games API v1");
    c.RoutePrefix = "swagger";
});

// Garantir parsing decimal invariante (ex.: "149.90" vindo de FormData) independente do idioma do SO
var invariantCulture = CultureInfo.InvariantCulture;
app.UseRequestLocalization(new RequestLocalizationOptions
{
    DefaultRequestCulture = new Microsoft.AspNetCore.Localization.RequestCulture(invariantCulture),
    SupportedCultures = new List<CultureInfo> { invariantCulture },
    SupportedUICultures = new List<CultureInfo> { invariantCulture }
});

// Ordem correta de middlewares no ASP.NET Core
app.UseCors("AllowAll");

app.UseAuthentication();
app.UseAuthorization();

// Endpoint de Health Check para Docker / monitoramento
app.MapGet("/health", () => Results.Ok(new { status = "Healthy", timestamp = DateTime.UtcNow }));

app.MapControllers();

app.Run();
