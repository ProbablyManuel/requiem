using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Resources;
using System.Runtime.CompilerServices;
using Hocon;
using Mutagen.Bethesda;
using Mutagen.Bethesda.Plugins;
using Mutagen.Bethesda.Plugins.Analysis.DI;
using Mutagen.Bethesda.Plugins.Order;
using Mutagen.Bethesda.Skyrim;
using Noggog;
using Reqtificator.Configuration;
using Reqtificator.Events;
using Reqtificator.Events.Outcomes;
using Reqtificator.StaticReferences;
using Reqtificator.Utils;
using Serilog;
using Serilog.Events;

[assembly: CLSCompliant(false)]
[assembly: InternalsVisibleTo("ReqtificatorTest")]
[assembly: InternalsVisibleTo("DynamicProxyGenAssembly2")] //for mocking internal entities
[assembly: NeutralResourcesLanguage("en-US")]


namespace Reqtificator
{
    internal class Backend
    {
        private static readonly ModKey PatchModKey = ModKey.FromNameAndExtension("Requiem for the Indifferent.esp");
        private static readonly ModKey RequiemModKey = new("Requiem", ModType.Plugin);

        private readonly GameRelease _release;
        private readonly InternalEvents _events;
        private readonly MainLogicExecutor _executor;
        private readonly ReqtificatorLogContext _logs;
        private readonly GameContext _context;
        private readonly RequiemVersion _version;
        private readonly bool _saveUserSettings;

        public Backend(InternalEvents eventsQueue, ReqtificatorLogContext logContext, GameRelease? requestedRelease, bool saveUserSettings)
        {
            _events = eventsQueue;
            _logs = logContext;
            _saveUserSettings = saveUserSettings;
            _release = requestedRelease
                ?? (GameContext.IsAvailable(GameRelease.SkyrimSEGog) ? GameRelease.SkyrimSEGog : GameRelease.SkyrimSE);

            var buildInfo = HoconConfigurationFactory.FromResource<Backend>("VersionInfo");
            _version = new RequiemVersion(buildInfo.GetInt("versionNumber"), buildInfo.GetString("versionName"));
            Log.Information($"game release: {_release}");
            Log.Information($"working directory: {Directory.GetCurrentDirectory()}");
            Log.Information($"patcher version: {_version}");
            Log.Information($"build git branch: {buildInfo.GetString("gitBranch")}");
            Log.Information($"build git revision: {buildInfo.GetString("gitRevision")}");

            _context = GameContext.GetRequiemContext(_release, PatchModKey);

            Log.Information("load order:");
            _context.ActiveMods.WithIndex().ForEach(m => Log.Information($"  {m.Index} - {m.Item.ModKey}"));

            ValidateSkyrimFound();
            ValidateRequiemFound();

            //TODO: update base folder for configurations if needed
            string configFolder = Path.Combine(_context.DataFolder, "Reqtificator", "Config");
            Log.Information($"configuration folder: {configFolder}");

            var reqtificatorConfig = ReqtificatorConfig.LoadFromConfigs(configFolder, _context.ActiveMods, _events);


            _executor = new MainLogicExecutor(_events, _context, reqtificatorConfig, _version);

            var userConfig = LoadAndVerifyUserSettings(_context);

            var readyToPatchState = ReqtificatorState.ReadyToPatch(userConfig, _context.ActiveMods.Select(x => x.ModKey));
            _events.PublishState(readyToPatchState);
            Log.Information("Ready to patch: userConfig detected\r\n{userConfig}", userConfig);

            var loadOrder = LoadAndVerifyLoadOrder(readyToPatchState);

            _events.PatchRequested += (_, updatedSettings) => { HandlePatchRequest(updatedSettings, loadOrder); };
        }

        private void ValidateSkyrimFound()
        {
            if (!File.Exists("Skyrim.esm"))
            {
                Log.Error("Could not find Skyrim.esm in working directory");
                _events.PublishState(ReqtificatorState.Stopped(ReqtificatorOutcome.MissingSkyrim));
            }
        }

        private void ValidateRequiemFound()
        {
            if (_context.ActiveMods.All(x => x.ModKey != RequiemModKey))
            {
                Log.Error("Could not find Requiem.esp in active mods");
                _events.PublishState(ReqtificatorState.Stopped(ReqtificatorOutcome.MissingRequiem));
            }
        }

        private void HandlePatchRequest(UserSettings updatedSettings, ILoadOrder<IModListing<ISkyrimModGetter>> loadOrder)
        {
            try
            {
                var logLevel = updatedSettings.VerboseLogging ? LogEventLevel.Debug : LogEventLevel.Information;
                _logs.LogLevel.MinimumLevel = logLevel;
                if (_saveUserSettings)
                {
                    updatedSettings.WriteToFile(Path.Combine(_context.DataFolder, "Reqtificator", "UserSettings.json"));
                }
                var generatedPatch = GeneratePatch(loadOrder, updatedSettings, PatchModKey);
                Log.Information("done patching, now exporting to disk");

                _events.PublishState(ReqtificatorState.Patching(90, "Saving Patch"));
                var exportedPlugins = WritePatchToDisk(generatedPatch, _context.DataFolder, loadOrder);
                Log.Information("done exporting");
                _events.PublishState(ReqtificatorState.Stopped(ReqtificatorOutcome.Success(exportedPlugins)));
            }
            catch (Exception ex)
            {
                Log.Error(ex, "Patching process failed!");
                _events.PublishState(ReqtificatorState.Stopped(ReqtificatorFailure.CausedBy(ex)));
                throw;
            }
        }

        private ILoadOrder<IModListing<ISkyrimModGetter>> LoadAndVerifyLoadOrder(ReqtificatorState stateToReturnTo)
        {
            var loadOrder = LoadOrder.Import<ISkyrimModGetter>(_context.DataFolder, _context.ActiveMods, _context.Release);
            var checkResult = SetupValidation.VerifySetup(loadOrder, _version);
            if (checkResult is not null)
            {
                _events.PublishState(ReqtificatorState.Stopped(checkResult));
                if (checkResult.Status != PatchStatus.WARNING && checkResult is ReqtificatorFailure failure) { throw failure.Exception; }
                _events.PublishState(stateToReturnTo);
            }
            return loadOrder;
        }

        public static UserSettings LoadAndVerifyUserSettings(GameContext context)
        {
            string userConfigFile = Path.Combine(context.DataFolder, "Reqtificator", "UserSettings.json");
            var userConfig = UserSettings.LoadUserSettings(userConfigFile);

            return userConfig;
        }


        public SkyrimMod GeneratePatch(ILoadOrder<IModListing<ISkyrimModGetter>> loadOrder, UserSettings userConfig, ModKey patchModKey)
        {
            try
            {

                Log.Information("start patching");

                return _executor.GeneratePatch(loadOrder, userConfig, patchModKey) switch
                {
                    Success<SkyrimMod> s => s.Value,
                    Failed<SkyrimMod> f => throw f.Error,
                    _ => throw new NotImplementedException()
                };
            }
            catch (Exception ex)
            {
                Log.Error(ex, "things did not go according to plan");
                _events.PublishState(ReqtificatorState.Stopped(ReqtificatorFailure.CausedBy(ex)));
                throw;
            }
        }

        /// <summary>
        /// Writes the patch and returns the file names of all plugins it consists of. The number of plugins is stored in
        /// the patch, so that Requiem can verify in game that none of them is missing.
        /// </summary>
        public static IReadOnlyList<string> WritePatchToDisk(SkyrimMod generatedPatch, string outputDirectory, ILoadOrder<IModListing<ISkyrimModGetter>> loadOrder)
        {
            // the same split is done by Mutagen during the export, but it doesn't expose the number of plugins
            var splitPatch = new MultiModFileSplitter().Split<ISkyrimMod, ISkyrimModGetter>(generatedPatch, 254);
            int expectedCount = Math.Max(1, splitPatch.Count);
            if (generatedPatch.Globals.TryGetValue(GlobalVariables.PatchPluginCount.FormKey, out var pluginCount))
            {
                pluginCount.RawFloat = expectedCount;
            }

            var plugins = WriteWithAutoSplit(generatedPatch, outputDirectory, loadOrder);
            if (plugins.Count != expectedCount)
            {
                throw new InvalidOperationException($"expected {expectedCount} plugins after exporting the patch, but got {plugins.Count}");
            }
            Log.Information($"exported plugins: {string.Join(", ", plugins)}");
            return plugins;
        }

        private static List<string> WriteWithAutoSplit(SkyrimMod generatedPatch, string outputDirectory, ILoadOrder<IModListing<ISkyrimModGetter>> loadOrder)
        {
            //TODO: remove when https://github.com/Mutagen-Modding/Mutagen/issues/706 is fixed
            StaleSplitFileCleanup.DeleteSplitFiles(generatedPatch.ModKey, outputDirectory);

            generatedPatch.BeginWrite
                .ToPath(Path.Combine(outputDirectory, generatedPatch.ModKey.FileName))
                .WithLoadOrder(loadOrder)
                .WithAutoSplit()
                .Write();

            var plugins = new List<string> { generatedPatch.ModKey.FileName };
            string nextPlugin = SplitFileName(generatedPatch.ModKey, 2);
            while (File.Exists(Path.Combine(outputDirectory, nextPlugin)))
            {
                plugins.Add(nextPlugin);
                nextPlugin = SplitFileName(generatedPatch.ModKey, plugins.Count + 1);
            }
            return plugins;
        }

        private static string SplitFileName(ModKey modKey, int index)
        {
            return new ModKey($"{modKey.Name}_{index}", modKey.Type).FileName;
        }
    }
}