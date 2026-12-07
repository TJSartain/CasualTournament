//
//  CreateTournamentView.swift
//  Casual Tournament
//

import SwiftUI

struct CreateTournamentView: View {

    @State private var viewModel: CreateTournamentViewModel
    @State private var isReordering = false
    @State private var isAddingTeam = false
    @State private var newTeamName = ""
    @State private var teamBeingRenamed: TeamDraft?
    @State private var renameText = ""
    @FocusState private var nameFieldFocused: Bool

    init(viewModel: CreateTournamentViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        Form {
            Section {
                TextField("Tournament Name", text: $viewModel.tournamentName)
                    .focused($nameFieldFocused)
                    .accessibilityLabel("Tournament Name")
                DatePicker("Date", selection: $viewModel.date, displayedComponents: .date)
                TextField("Location", text: $viewModel.location)
                    .accessibilityLabel("Location")
            }

            Section("Format") {
                Toggle("Double Elimination", isOn: $viewModel.isDoubleElimination)
                if viewModel.isDoubleElimination {
                    Picker("Rank 3rd/4th Place", selection: $viewModel.thirdPlaceRanking) {
                        ForEach(ThirdPlaceRanking.allCases, id: \.self) { ranking in
                            Text(ranking.title).tag(ranking)
                        }
                    }
                }
            }

            Section("Competitors") {
                ForEach(viewModel.teams) { team in
                    Text(team.name)
                        .swipeActions(edge: .leading) {
                            Button("Rename") {
                                teamBeingRenamed = team
                                renameText = team.name
                            }
                            .tint(AppColors.renameAction)
                        }
                        .swipeActions(edge: .trailing) {
                            Button(role: .destructive) {
                                viewModel.deleteTeam(team)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                            .tint(AppColors.deleteAction)
                        }
                }
                .onMove(perform: viewModel.moveTeams)

                Button {
                    newTeamName = ""
                    isAddingTeam = true
                } label: {
                    Label("Add Team", systemImage: "plus")
                }
            }
        }
        .environment(\.editMode, .constant(isReordering ? .active : .inactive))
        .navigationTitle("Create a Tournament")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(isReordering ? "Done" : "Reorder") {
                    isReordering.toggle()
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button("Begin", action: viewModel.beginTournamentTapped)
                .buttonStyle(.borderedProminent)
                .tint(AppColors.accent)
                .frame(maxWidth: .infinity, minHeight: 44)
                .padding()
        }
        .task { nameFieldFocused = true }
        .alert("Oops", isPresented: errorAlertBinding) {
            Button("OK") { viewModel.errorMessage = nil }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .alert("Team Entry", isPresented: $isAddingTeam) {
            TextField("<enter name>", text: $newTeamName)
            Button("Add Team") { viewModel.addTeamTapped(named: newTeamName) }
            Button("Cancel", role: .cancel) {}
        }
        .alert("Modify Team Name", isPresented: renameAlertBinding) {
            TextField("Team name", text: $renameText)
            Button("Rename") {
                if let team = teamBeingRenamed {
                    viewModel.renameTeam(team, to: renameText)
                }
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private var errorAlertBinding: Binding<Bool> {
        Binding(get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.errorMessage = nil } })
    }

    private var renameAlertBinding: Binding<Bool> {
        Binding(get: { teamBeingRenamed != nil }, set: { if !$0 { teamBeingRenamed = nil } })
    }
}
